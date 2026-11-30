import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:clipshare/core/constants/platform_constants.dart';
import 'package:clipshare/core/database/app_database.dart';
import 'package:clipshare/core/database/app_database_provider.dart';
import 'package:clipshare/core/database/dao/history_dao.dart';
import 'package:clipshare/core/database/dao/operation_record_dao.dart';
import 'package:clipshare/core/database/tables/device.dart';
import 'package:clipshare/core/database/tables/operation_record.dart';
import 'package:clipshare/core/extensions/file_extension.dart';
import 'package:clipshare/core/platform/channels/android/android_channel_provider.dart';
import 'package:clipshare/core/runtime/snowflake/id_provider.dart';
import 'package:clipshare/core/services/clipboard/clipboard_source_provider.dart';
import 'package:clipshare/core/services/device/device_provider.dart';
import 'package:clipshare/core/services/device/local_device_info.dart';
import 'package:clipshare/core/services/device/local_device_info_provider.dart';
import 'package:clipshare/core/services/rules/rules_provider.dart';
import 'package:clipshare/core/services/tag/tag_provider.dart';
import 'package:clipshare/core/services/transport/message_sender/message_sender_provider.dart';
import 'package:clipshare/core/services/transport/message_sync/sync_push_provider.dart';
import 'package:clipshare/core/settings/app_paths/app_paths_provider.dart';
import 'package:clipshare/core/settings/clipboard/clipboard_settings.dart';
import 'package:clipshare/core/settings/clipboard/clipboard_settings_provider.dart';
import 'package:clipshare/core/settings/forward/forward_settings_provider.dart';
import 'package:clipshare/core/settings/notification/notification_settings_provider.dart';
import 'package:clipshare/l10n/translation_key.dart';
import 'package:clipshare/shared/enums/history_content_type.dart';
import 'package:clipshare/shared/extensions/string_extension.dart';
import 'package:clipshare/shared/models/module.dart';
import 'package:clipshare/shared/models/op_method.dart';
import 'package:clipshare/shared/models/rule/rule_apply_result.dart';
import 'package:clipshare/shared/utils/file_util.dart';
import 'package:clipshare/shared/utils/log.dart';
import 'package:clipshare/shared/utils/snowflake.dart';
import 'package:clipshare_clipboard_listener/clipboard_manager.dart';
import 'package:clipshare_clipboard_listener/enums.dart';
import 'package:clipshare_clipboard_listener/models/clipboard_source.dart';
import 'package:drift/drift.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import 'history_event.dart';

part 'history_recorder_provider.g.dart';

@Riverpod(keepAlive: true)
class HistoryRecorderNotifier extends _$HistoryRecorderNotifier {
  static const tag = 'HistoryRecorderNotifier';
  final _controller = StreamController<HistoryDeltaEvent>.broadcast();
  final _rawEvents = StreamController<RawHistoryEvent>.broadcast();

  ///内部 delta 入口：本地采集与外部广播统一汇入，按序维护 _latest 后经唯一出口转发
  final _deltaIn = StreamController<HistoryDeltaEvent>();

  ClipboardSettings get _clipboardSettings => ref.read(clipboardSettingsProvider).requireValue;

  Snowflake get _idGenerator => ref.read(idProvider);

  BaseDeviceInfo get _self => ref.read(localDeviceInfoProvider).requireValue.baseDeviceInfo;

  HistoryDao get _historyDao => ref.read(appDbProvider).requireValue.historyDao;

  OperationRecordDao get _opRecordDao => ref.read(appDbProvider).requireValue.operationRecordDao;

  RulesExecutorNotifier get _rulesExecutor => ref.read(rulesExecutorProvider.notifier);

  MessageSenderNotifier get _messageSender => ref.read(messageSenderProvider.notifier);

  SyncPushNotifier get _syncPushNotifier => ref.read(syncPushProvider.notifier);

  /// 下游订阅此 Stream 获取已处理的事件
  Stream<HistoryDeltaEvent> get events => _controller.stream;
  History? _latest;

  History? get latest => _latest;

  @override
  Future<void> build() async {
    await refreshLatest();
    unawaited(_listen());
    unawaited(_maintainLatest());
    ref.onDispose(_controller.close);
    ref.onDispose(_rawEvents.close);
    ref.onDispose(_deltaIn.close);
  }

  void emitRaw(RawHistoryEvent event) {
    _rawEvents.add(event);
  }

  void emitDelta(HistoryDeltaEvent event) {
    _deltaIn.add(event);
  }

  ///内部 delta 消费：维护 _latest 后经唯一出口转发
  Future<void> _maintainLatest() async {
    await for (final event in _deltaIn.stream) {
      if (event.isAdd && event.history.id > (_latest?.id ?? 0)) {
        _latest = event.history;
      } else if (event.isDelete && event.history.id == _latest?.id) {
        //删除命中 latest 时更新最新记录
        await refreshLatest();
      }
      _controller.add(event);
    }
  }

  ///重新查询全库最新记录刷新缓存
  Future<History?> refreshLatest() async {
    final latest = await _historyDao.getLatestHistory();
    _latest = latest;
    return latest;
  }

  Future<void> _listen() async {
    await for (var rawEvent in _rawEvents.stream) {
      try {
        await _process(rawEvent);
      } catch (err, stack) {
        logger.error(tag, err, stack);
      }
    }
  }

  ///处理原始事件，入库去重等
  Future<void> _process(RawHistoryEvent event) async {
    History? history = event.history;
    var content = history.content;
    //空内容
    if (content.isEmpty) {
      return;
    }
    //和上次复制的内容相同
    if (_latest?.type == history.type && _latest?.content == content) {
      return;
    }
    history = await _preProcess(history);
    if (history == null) {
      return;
    }

    final (historyResult, ruleResult) = await _applyRules(history, event.source);
    history = historyResult;
    if (history == null) {
      return;
    }
    history = await _processSource(history, event.source);
    //处理数据库
    final deltaEvent = await _addData(history, ruleResult, event.sync);
    if (deltaEvent == null) {
      return;
    }
    _deltaIn.add(deltaEvent);
  }

  ///预处理
  Future<History?> _preProcess(History history) async {
    var content = history.content;
    final type = HistoryContentType.parse(history.type);
    int size = content.length;
    switch (type) {
      case HistoryContentType.text:
        if (_checkExceedMaxLength(size)) {
          return null;
        }
        break;
      case HistoryContentType.image:
        //如果上次也是复制的图片/文件，判断其md5与本次比较，若相同则跳过
        if (_latest?.type == HistoryContentType.image.value) {
          var md51 = await File(_latest!.content).md5;
          var md52 = await File(content).md5;
          //两次的图片存在且相同，跳过。
          if (md51 == md52 && md51 != null) {
            return null;
          }
        }
        final appPaths = ref.read(appPathsProvider).requireValue;
        //移动到设置的路径然后删除临时文件
        var tempFile = File(content);
        size = await tempFile.length();
        var newPath = '${isAndroid ? appPaths.androidPrivatePicturesPath : appPaths.screenShotStorePath}/${tempFile.fileName}';
        var newFile = File(newPath);
        //todo 如果开启了自定义图片保存以及截图复制，是否会导致冲突？
        FileUtil.moveFile(content, newPath);
        content = newFile.normalizePath;
        history = history.copyWith(content: content);
        break;
      case HistoryContentType.notification:
        final notificationSettings = ref.read(notificationSettingsProvider).requireValue;
        if (!notificationSettings.enableRecordNotification) {
          logger.warn(tag, 'Not allow to record notification');
          return null;
        }
        break;
      default:
    }
    return history;
  }

  ///应用规则
  Future<(History?, RuleApplyResult?)> _applyRules(History history, ClipboardSource? source) async {
    final type = HistoryContentType.parse(history.type);
    var content = history.content;
    var applyResult = await _rulesExecutor.apply(type, content, source);
    if (applyResult.result?.isDropped ?? false) {
      //截取最大长度
      final logContent = '${content.substringMinLen(0, 20)}...';
      //丢弃
      logger.info(tag, 'content: $logContent，dropped');
      return (null, null);
    }
    final extracted = applyResult.result?.extractedContent;
    if (extracted.isNotNullAndEmpty) {
      //提取内容不为空，尝试复制
      await clipboardManager.copy(ClipboardContentType.text, extracted!);
      history = history.copyWith(extracted: Value(extracted));
    }
    //只有执行成功的结果才用于改写内容，执行失败或忽略时保留原始内容
    final ruleResult = applyResult.success ? applyResult.result : null;
    switch (type) {
      case HistoryContentType.notification:
        content = jsonEncode({
          'title': ruleResult?.title ?? TranslationKey.unknown.tr,
          'content': ruleResult?.content ?? TranslationKey.unknown.tr,
        });
        break;
      default:
        content = ruleResult?.content ?? content;
    }
    if (history.content == content) {
      return (history, applyResult.result);
    }
    return (
      history.copyWith(content: content),
      applyResult.result,
    );
  }

  ///处理剪贴板来源
  Future<History> _processSource(History history, ClipboardSource? source) async {
    final type = HistoryContentType.parse(history.type);
    if (_clipboardSettings.sourceRecord || type == HistoryContentType.notification) {
      if (source != null) {
        // 记录来源到来源库，并通知其他设备同步
        final clipboardSource = ref.read(clipboardSourceProvider.notifier);
        await clipboardSource.addOrUpdate(
          AppInfo(
            id: _idGenerator.nextId(),
            appId: source.id,
            devId: _self.guid,
            name: source.name,
            iconB64: source.iconB64 ?? '',
          ),
          true,
        );
        history = history.copyWith(source: Value(source.id));
      }
    } else {
      if (history.source != null) {
        history = history.copyWith(source: const Value(null));
      }
    }
    return history;
  }

  ///添加数据库数据
  Future<HistoryDeltaEvent?> _addData(History history, RuleApplyResult? applyResult, bool shouldSync, [bool notify = true]) async {
    final contentType = HistoryContentType.parse(history.type);
    if (_clipboardSettings.sendBroadcastOnAdd) {
      final androidChannel = ref.read(androidChannelProvider.notifier);
      final deviceState = await ref.read(deviceProvider.future);
      final deviceName = deviceState.getStoredName(history.devId);
      androidChannel.sendHistoryChangedBroadcast(contentType, history.content, history.devId, deviceName ?? unknownDeviceName);
    }
    var cnt = await _historyDao.add(history);
    if (cnt <= 0) {
      return null;
    }
    //todo
    // notifyHistoryWindow();
    if (!shouldSync) {
      final source = history.source;
      final sourceService = await ref.read(clipboardSourceProvider.future);
      final appInfo = sourceService.getAppInfoByAppId(source);
      // //若同步的数据有来源信息但是本地未缓存，则请求同步该来源信息
      if (source != null && appInfo == null) {
        await _messageSender.sendToDevice(history.devId, .reqAppInfo, {'appId': source});
      }
      return HistoryDeltaEvent(history: history, operation: OpMethod.add);
    }
    final syncDisabled = applyResult?.isSyncDisabled ?? false;
    //阻止同步的记录不生成操作记录
    if (!syncDisabled) {
      final opRecord = newOperationRecord(
        _idGenerator,
        _self,
        Module.history,
        OpMethod.add,
        history.id.toString(),
      );
      await _opRecordDao.add(opRecord);
      //允许同步且通知
      if (notify) {
        await _syncPushNotifier.pushRecord(opRecord);
        final forwardSettings = await ref.read(forwardSettingsProvider.future);
        //若启用存储同步, 检查是否同步成功
        if (forwardSettings.enableStorageSync) {
          final record = await _opRecordDao.getById(opRecord.id);
          if (record != null && record.storageSync == true) {
            await _historyDao.setSync(history.id, true);
            history = history.copyWith(sync: true);
          }
        }
      }
    }

    final tags = <String>{};
    tags.addAll(applyResult?.tags ?? {});
    switch (contentType) {
      case HistoryContentType.sms:
        tags.add(TranslationKey.sms.tr);
        break;
      case HistoryContentType.notification:
        tags.add(TranslationKey.notification.tr);
        break;
      default:
    }
    if (tags.isNotEmpty) {
      final tagNotifier = ref.read(tagProvider.notifier);
      //记录不向外同步时（阻止同步/不通知），标签也仅保留本地，避免在对端产生无对应历史的孤儿标签
      final notifyPeers = !syncDisabled && notify;
      for (var tagName in tags) {
        try {
          await tagNotifier.add(
            HistoryTag(
              id: _idGenerator.nextId(),
              hisId: history.id,
              tagName: tagName,
            ),
            notifyPeers: notifyPeers,
          );
        } catch (err, stack) {
          logger.error(tag, 'add tag failed. hisId=${history.id}, tagName=$tagName', stack);
        }
      }
    }
    return HistoryDeltaEvent(history: history, operation: OpMethod.add);
  }

  ///检查是否超出最大长度
  bool _checkExceedMaxLength(int n) {
    final maxLength = _clipboardSettings.recordMaxLength;
    //超出设定大小则忽略
    if (maxLength > 0 && n > maxLength) {
      logger.warn(tag, 'Record length $n > RecordMaxLength($maxLength)');
      return true;
    }
    return false;
  }
}
