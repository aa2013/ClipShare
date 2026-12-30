import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:clipshare/core/constants/platform_constants.dart';
import 'package:clipshare/core/database/app_database.dart';
import 'package:clipshare/core/database/dao/history_dao.dart';
import 'package:clipshare/core/database/dao/operation_record_dao.dart';
import 'package:clipshare/core/database/extensions/history_extension.dart';
import 'package:clipshare/core/database/tables/device.dart';
import 'package:clipshare/core/database/tables/operation_record.dart';
import 'package:clipshare/core/extensions/file_extension.dart';
import 'package:clipshare/core/extensions/ref_extension.dart';
import 'package:clipshare/core/platform/channels/android/android_channel_provider.dart';
import 'package:clipshare/core/runtime/snowflake/id_provider.dart';
import 'package:clipshare/core/services/clipboard/clipboard_source_provider.dart';
import 'package:clipshare/core/services/device/device_provider.dart';
import 'package:clipshare/core/services/device/local_device_info.dart';
import 'package:clipshare/core/services/device/local_device_info_provider.dart';
import 'package:clipshare/core/services/ocr/history_ocr_provider.dart';
import 'package:clipshare/core/services/rules/rules_provider.dart';
import 'package:clipshare/core/services/tag/tag_provider.dart';
import 'package:clipshare/core/services/transport/message_sender/message_sender_provider.dart';
import 'package:clipshare/core/services/transport/message_sync/sync_push_provider.dart';
import 'package:clipshare/core/settings/app_paths/app_paths_provider.dart';
import 'package:clipshare/core/settings/clipboard/clipboard_settings.dart';
import 'package:clipshare/core/settings/clipboard/clipboard_settings_provider.dart';
import 'package:clipshare/core/settings/forward/forward_settings_provider.dart';
import 'package:clipshare/core/settings/notification/notification_settings_provider.dart';
import 'package:clipshare/l10n/l10n.dart';
import 'package:clipshare/shared/enums/history_content_type.dart';
import 'package:clipshare/shared/extensions/string_extension.dart';
import 'package:clipshare/shared/models/rule/rule_apply_result.dart';
import 'package:clipshare/shared/utils/file_util.dart';
import 'package:clipshare/shared/utils/log.dart';
import 'package:clipshare/shared/utils/snowflake.dart';
import 'package:clipshare_clipboard_listener/clipboard_manager.dart';
import 'package:clipshare_clipboard_listener/enums.dart';
import 'package:clipshare_clipboard_listener/models/clipboard_source.dart';
import 'package:drift/drift.dart';
import 'package:flutter/foundation.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import 'history_event.dart';

part 'history_recorder_provider.g.dart';

/// 同步新增历史的处理结果。
enum SyncedHistoryAddResult {
  /// 已写入本地历史
  added,

  /// 按规则忽略（如超出最大记录长度），调用方仍应确认同步
  ignored,

  /// 写库失败
  failed,
}

@Riverpod(keepAlive: true)
class HistoryRecorderNotifier extends _$HistoryRecorderNotifier {
  static const tag = 'HistoryRecorderNotifier';
  final _controller = StreamController<HistoryDeltaEvent>.broadcast();
  final _rawEvents = StreamController<RawHistoryEvent>.broadcast();

  ///内部 delta 入口：本地采集与外部广播统一汇入，按序维护 _latest 后经唯一出口转发
  final _deltaIn = StreamController<HistoryDeltaEvent>();

  ClipboardSettings get _clipboardSettings =>
      ref.read(clipboardSettingsProvider).requireValue;

  Snowflake get _idGenerator => ref.read(idProvider);

  BaseDeviceInfo get _self =>
      ref.read(localDeviceInfoProvider).requireValue.baseDeviceInfo;

  HistoryDao get _historyDao => ref.historyDao;

  OperationRecordDao get _opRecordDao => ref.operationRecordDao;

  RulesExecutorNotifier get _rulesExecutor =>
      ref.read(rulesExecutorProvider.notifier);

  MessageSenderNotifier get _messageSender =>
      ref.read(messageSenderProvider.notifier);

  SyncPushNotifier get _syncPushNotifier => ref.read(syncPushProvider.notifier);

  AndroidChannelNotifier get _androidChannel =>
      ref.read(androidChannelProvider.notifier);

  TagNotifier get _tagNotifier => ref.read(tagProvider.notifier);

  HistoryOcrNotifier get _historyOcr => ref.read(historyOcrProvider.notifier);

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
      } else if (event.isUpdate && event.history.id == _latest?.id) {
        //更新命中 latest 时同步缓存内容，避免后续重复内容判断使用旧值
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
    final (historyResult, ruleResult) = await _applyRules(
      history,
      event.source,
    );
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
    // 采集侧是 OCR 的唯一触发点，入库与广播后再异步识别，避免阻塞记录流程
    if (history.canAutoOcr) {
      _historyOcr.recognizeAfterCapture(deltaEvent.history);
    }
  }

  ///预处理
  Future<History?> _preProcess(History history) async {
    var content = history.content;
    final HistoryContentType type = .parse(history.type);
    int size = content.length;
    switch (type) {
      case .text:
        if (_checkExceedMaxLength(size)) {
          return null;
        }
        break;
      case .image:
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
        var newPath =
            '${isAndroid ? appPaths.androidPrivatePicturesPath : appPaths.screenShotStorePath}/${tempFile.fileName}';
        var newFile = File(newPath);
        //todo 如果开启了自定义图片保存以及截图复制，是否会导致冲突？
        FileUtil.moveFile(content, newPath);
        content = newFile.normalizePath;
        history = history.copyWith(content: content);
        break;
      case .notification:
        final notificationSettings = ref
            .read(notificationSettingsProvider)
            .requireValue;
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
  Future<(History?, RuleApplyResult?)> _applyRules(
    History history,
    ClipboardSource? source,
  ) async {
    final HistoryContentType type = .parse(history.type);
    var content = history.content;
    var applyResult = await _rulesExecutor.apply(type, content, source);
    if (applyResult.result?.isDropped ?? false) {
      if (!kReleaseMode) {
        final logContent = '${content.substringMinLen(0, 20)}...';
        logger.info(tag, 'content: $logContent，dropped');
      }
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
      case .notification:
        final notification = jsonDecode(content) as Map<String, dynamic>;
        notification['title'] = ruleResult?.title ?? l10n.unknown;
        notification['content'] = ruleResult?.content ?? l10n.unknown;
        content = jsonEncode(notification);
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
  Future<History> _processSource(
    History history,
    ClipboardSource? source,
  ) async {
    final HistoryContentType type = .parse(history.type);
    if (_clipboardSettings.sourceRecord || type == .notification) {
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
  Future<HistoryDeltaEvent?> _addData(
    History history,
    RuleApplyResult? applyResult,
    bool shouldSync, [
    bool notify = true,
  ]) async {
    final HistoryContentType contentType = .parse(history.type);
    await _broadcastHistoryAdded(history, contentType);
    var cnt = await _historyDao.add(history);
    if (cnt <= 0) {
      return null;
    }
    //todo
    // notifyHistoryWindow();
    if (!shouldSync) {
      await _requestMissingSource(history);
      return HistoryDeltaEvent(history: history, operation: .add);
    }
    final syncDisabled = applyResult?.isSyncDisabled ?? false;
    //阻止同步的记录不生成操作记录
    if (!syncDisabled) {
      final opRecord = newOperationRecord(
        _idGenerator,
        _self,
        .history,
        .add,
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

    //记录不向外同步时（阻止同步/不通知），标签也仅保留本地，避免在对端产生无对应历史的孤儿标签
    final notifyPeers = !syncDisabled && notify;
    await _addHistoryTags(
      history,
      contentType,
      ruleTags: applyResult?.tags ?? const <String>{},
      notifyPeers: notifyPeers,
    );
    return HistoryDeltaEvent(history: history, operation: .add);
  }

  /// 记录一条仅本地的历史（如文件收发记录）：不生成同步操作记录、不推送同步，
  /// 广播的变更事件标记为非同步来源，保留 Android 新增广播等本地副作用。
  Future<void> recordLocal(History history) async {
    final deltaEvent = await _addData(history, null, false);
    if (deltaEvent == null) {
      return;
    }
    emitDelta(deltaEvent);
  }

  /// 记录同步新增的历史：执行最大长度校验、Android 新增广播、缺失来源请求与默认标签，
  /// 不生成同步操作记录与推送。
  Future<SyncedHistoryAddResult> recordSyncedAdd(History history) async {
    final contentType = HistoryContentType.parse(history.type);
    if (contentType == .text && _checkExceedMaxLength(history.size)) {
      return .ignored;
    }
    await _broadcastHistoryAdded(history, contentType);
    final cnt = await _historyDao.add(history);
    if (cnt <= 0) {
      return .failed;
    }
    await _requestMissingSource(history);
    await _addHistoryTags(
      history,
      contentType,
      ruleTags: const <String>{},
      notifyPeers: false,
    );
    return .added;
  }

  /// 按配置向 Android 广播新增历史。
  Future<void> _broadcastHistoryAdded(
    History history,
    HistoryContentType contentType,
  ) async {
    if (!_clipboardSettings.sendBroadcastOnAdd) {
      return;
    }
    final deviceState = await ref.read(deviceProvider.future);
    final deviceName = deviceState.getStoredName(history.devId);
    _androidChannel.sendHistoryChangedBroadcast(
      contentType,
      history.content,
      history.devId,
      deviceName ?? unknownDeviceName,
    );
  }

  /// 记录携带来源但本地未缓存时，向来源设备请求该来源信息。
  Future<void> _requestMissingSource(History history) async {
    final source = history.source;
    if (source == null) {
      return;
    }
    final sourceService = await ref.read(clipboardSourceProvider.future);
    final appInfo = sourceService.getAppInfoByAppId(source);
    if (appInfo == null) {
      await _messageSender.sendToDevice(history.devId, .reqAppInfo, {
        'appId': source,
      });
    }
  }

  /// 写入规则标签与短信/通知默认标签；[notifyPeers] 控制标签是否生成同步操作记录。
  Future<void> _addHistoryTags(
    History history,
    HistoryContentType contentType, {
    required Set<String> ruleTags,
    required bool notifyPeers,
  }) async {
    final tags = <String>{};
    tags.addAll(ruleTags);
    switch (contentType) {
      case .sms:
        tags.add(l10n.sms);
        break;
      case .notification:
        tags.add(l10n.notification);
        break;
      default:
    }
    if (tags.isEmpty) {
      return;
    }
    final tagNotifier = _tagNotifier;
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
        logger.error(
          tag,
          'add tag failed. hisId=${history.id}, tagName=$tagName',
          stack,
        );
      }
    }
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
