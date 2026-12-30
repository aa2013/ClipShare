import 'dart:convert';
import 'dart:io';

import 'package:clipshare/core/database/app_database.dart';
import 'package:clipshare/core/database/dao/app_info_dao.dart';
import 'package:clipshare/core/database/dao/device_dao.dart';
import 'package:clipshare/core/database/dao/history_dao.dart';
import 'package:clipshare/core/database/dao/history_tag_dao.dart';
import 'package:clipshare/core/database/dao/operation_record_dao.dart';
import 'package:clipshare/core/database/dao/rule_dao.dart';
import 'package:clipshare/core/database/dao/script_dao.dart';
import 'package:clipshare/core/database/dao/script_module_dao.dart';
import 'package:clipshare/core/database/extensions/history_extension.dart';
import 'package:clipshare/core/database/tables/device.dart';
import 'package:clipshare/core/database/tables/history.dart';
import 'package:clipshare/core/database/tables/history_tag.dart';
import 'package:clipshare/core/database/tables/operation_record.dart';
import 'package:clipshare/core/database/tables/rule.dart';
import 'package:clipshare/core/database/tables/script.dart';
import 'package:clipshare/core/database/tables/script_module.dart';
import 'package:clipshare/core/extensions/file_extension.dart';
import 'package:clipshare/core/extensions/ref_extension.dart';
import 'package:clipshare/core/runtime/snowflake/id_provider.dart';
import 'package:clipshare/core/services/clipboard/clipboard_source_provider.dart';
import 'package:clipshare/core/services/device/device_provider.dart';
import 'package:clipshare/core/services/device/local_device_info.dart';
import 'package:clipshare/core/services/device/local_device_info_provider.dart';
import 'package:clipshare/core/services/transport/message_sender/message_sender_provider.dart';
import 'package:clipshare/core/services/transport/message_sync/message_sync_provider.dart';
import 'package:clipshare/core/services/transport/models/sync_payload.dart';
import 'package:clipshare/core/settings/sync/sync_settings_provider.dart';
import 'package:clipshare/shared/models/app/version.dart';
import 'package:clipshare/shared/utils/snowflake.dart';
import 'package:drift/drift.dart' show Value;
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'sync_push_provider.g.dart';

/// 负责把本地操作记录补全为同步载荷并推送给对端，
/// 与接收侧的 [MessageSyncNotifier] 事件流成对存在。
@Riverpod(keepAlive: true)
class SyncPushNotifier extends _$SyncPushNotifier {

  ///时区偏移配置
  final _timeZoneOffsetSeconds = DateTime.now().timeZoneOffset.inSeconds;

  OperationRecordDao get _opRecordDao => ref.operationRecordDao;

  HistoryDao get _historyDao => ref.historyDao;

  HistoryTagDao get _historyTagDao => ref.historyTagDao;

  DeviceDao get _deviceDao => ref.deviceDao;

  RuleDao get _ruleDao => ref.ruleDao;

  ScriptModuleDao get _scriptModuleDao => ref.scriptModuleDao;

  ScriptDao get _scriptDao => ref.scriptDao;

  AppInfoDao get _appInfoDao => ref.appInfoDao;

  MessageSenderNotifier get _messageSender => ref.read(messageSenderProvider.notifier);

  DeviceState get _deviceState => ref.read(deviceProvider).requireValue;

  Snowflake get _snowflake => ref.read(idProvider);

  BaseDeviceInfo get _baseDevInfo => ref.read(localDeviceInfoProvider).requireValue.baseDeviceInfo;

  @override
  void build() {}

  /// 按模块把操作记录补全为完整同步载荷。
  /// 实体已被删除且操作本身不是删除时，[SyncPayload.shouldRemove] 为 true，
  /// 调用方应清理该本地记录而不是继续发送。
  Future<SyncPayload> buildPayload(OperationRecord record) async {
    final Future<bool> Function(OperationRecord, Map<String, dynamic>) processFunc;
    switch (record.module) {
      case .device:
        processFunc = _processDevicePayload;
        break;
      case .tag:
        processFunc = _processTagPayload;
        break;
      case .history:
        processFunc = _processHistoryPayload;
        break;
      case .historyTop:
      case .historySource:
        processFunc = _processHistoryTopOrSourcePayload;
        break;
      case .historyOcr:
        processFunc = _processHistoryOcrPayload;
        break;
      case .rule:
        processFunc = _processRulePayload;
        break;
      case .scriptModule:
        processFunc = _processScriptModulePayload;
        break;
      case .script:
        processFunc = _processScriptPayload;
        break;
      case .appInfo:
        processFunc = _processAppInfoPayload;
        break;
      default:
        throw 'UnSupported module: ${record.module.name}';
    }
    final payload = record.toJson();
    final shouldRemove = await processFunc(record, payload);
    return SyncPayload(shouldRemove: shouldRemove, data: payload);
  }

  ///region process payload

  Future<bool> _processDevicePayload(OperationRecord record, Map<String, dynamic> payload) async {
    var shouldRemove = false;
    final device = await _deviceDao.getById(record.data);
    if (device == null) {
      if (record.method == .delete) {
        payload['data'] = emptyDevice(guid: record.data).toJson();
      } else {
        shouldRemove = true;
      }
    } else {
      payload['data'] = device.toJson();
    }
    return shouldRemove;
  }

  Future<bool> _processTagPayload(OperationRecord record, Map<String, dynamic> payload) async {
    var shouldRemove = false;
    final id = int.parse(record.data);
    final tag = await _historyTagDao.getById(id);
    if (tag == null) {
      if (record.method == .delete) {
        payload['data'] = emptyHistoryTag(id: id).toJson();
      } else {
        shouldRemove = true;
      }
    } else {
      payload['data'] = tag.toJson();
    }
    return shouldRemove;
  }

  Future<bool> _processHistoryPayload(OperationRecord record, Map<String, dynamic> payload) async {
    var shouldRemove = false;
    final id = int.parse(record.data);
    final history = await _historyDao.getById(id);
    if (history == null) {
      if (record.method == .delete) {
        payload['data'] = emptyHistory(id: id).toJson();
      } else {
        shouldRemove = true;
      }
    } else {
      final historyPayload = await _buildHistoryPayload(history);
      if (historyPayload == null) {
        shouldRemove = true;
      } else {
        payload['data'] = historyPayload;
      }
    }
    return shouldRemove;
  }

  Future<bool> _processHistoryTopOrSourcePayload(OperationRecord record, Map<String, dynamic> payload) async {
    var shouldRemove = false;
    final id = int.parse(record.data);
    final history = await _historyDao.getById(id);
    if (history == null) {
      if (record.method == .delete) {
        payload['data'] = emptyHistory(id: id).toJson();
      } else {
        shouldRemove = true;
      }
    } else {
      // 这两个模块只关心主键对应的单个字段，其余大字段置空可显著减小传输量
      payload['data'] = history.copyWith(content: '', extracted: const Value(null), ocrText: const Value(null), ocrData: const Value(null)).toJson();
    }
    return shouldRemove;
  }

  /// 文字识别结果只关心主键、ocrText 与 ocrData，历史删除时用空记录占位供对端清理。
  ///
  /// ocrText 与 ocrData 必须原样带上：接收侧的解析器只从该载荷读取识别结果，
  /// 置空会让对端永远收不到文本，只能等整行历史同步。
  Future<bool> _processHistoryOcrPayload(OperationRecord record, Map<String, dynamic> payload) async {
    var shouldRemove = false;
    final id = int.parse(record.data);
    final history = await _historyDao.getById(id);
    if (history == null) {
      if (record.method == .delete) {
        payload['data'] = emptyHistory(id: id).toJson();
      } else {
        shouldRemove = true;
      }
    } else {
      payload['data'] = history.copyWith(content: '', extracted: const Value(null)).toJson();
    }
    return shouldRemove;
  }

  Future<bool> _processRulePayload(OperationRecord record, Map<String, dynamic> payload) async {
    var shouldRemove = false;
    final id = int.parse(record.data);
    final rule = await _ruleDao.getById(id);
    if (rule == null) {
      if (record.method == .delete) {
        payload['data'] = ruleToSyncPayload(emptyRule().copyWith(id: id));
      } else {
        shouldRemove = true;
      }
    } else {
      payload['data'] = ruleToSyncPayload(rule);
    }
    return shouldRemove;
  }

  Future<bool> _processScriptModulePayload(OperationRecord record, Map<String, dynamic> payload) async {
    var shouldRemove = false;
    final module = await _scriptModuleDao.getByName(record.data);
    if (module == null) {
      if (record.method == .delete) {
        payload['data'] = scriptModuleToSyncPayload(
          emptyScriptModule().copyWith(moduleName: record.data),
        );
      } else {
        shouldRemove = true;
      }
    } else {
      payload['data'] = scriptModuleToSyncPayload(module);
    }
    return shouldRemove;
  }

  Future<bool> _processScriptPayload(OperationRecord record, Map<String, dynamic> payload) async {
    var shouldRemove = false;
    final id = int.parse(record.data);
    final script = await _scriptDao.getById(id);
    if (script == null) {
      if (record.method == .delete) {
        payload['data'] = scriptToSyncPayload(emptyScript(id: id));
      } else {
        shouldRemove = true;
      }
    } else {
      payload['data'] = scriptToSyncPayload(script);
    }
    return shouldRemove;
  }

  Future<bool> _processAppInfoPayload(OperationRecord record, Map<String, dynamic> payload) async {
    var shouldRemove = false;
    final appInfo = await _appInfoDao.getById(int.parse(record.data));
    if (appInfo == null) {
      shouldRemove = true;
    } else {
      // 旧协议中来源信息以 JSON 字符串承载，对端按字符串解析
      payload['data'] = jsonEncode(appInfo.toJson());
    }
    return shouldRemove;
  }

  ///endregion

  /// 推送单条操作记录到所有在线设备。
  Future<void> pushRecord(OperationRecord record) async {
    final payload = await buildPayload(record);
    if (payload.shouldRemove) {
      await _opRecordDao.deleteByIds([record.id]);
      return;
    }
    await _messageSender.sendToAll(.sync, payload.data, peerMinVersion: record.module.minPeerVersion);
  }

  /// 响应 reqMissingData，把本机尚未被目标设备同步过的记录补推过去。
  /// [fromDevId] 为请求方设备，来源信息也只补推请求方已安装应用对应的条目。
  Future<void> sendMissingData({
    required BaseDeviceInfo targetDev,
    required String fromDevId,
    required List<String> syncedAppIds,
  }) async {
    final syncOutdateLimitTime = ref.read(syncSettingsProvider).requireValue.syncOutdateLimitTime;
    final records = await _opRecordDao.getSyncRecord(
      targetDev.guid,
      fromDevId,
      syncOutdateLimitTime,
      _timeZoneOffsetSeconds,
    );
    // 来源信息没有操作记录，需要按请求方已同步的列表临时补齐
    final pending = [
      ..._buildUnsyncedAppInfoRecords(fromDevId, syncedAppIds),
      ...records,
    ];
    for (var i = 0; i < pending.length; i++) {
      final record = pending[i];
      // 对端版本不支持该模块时跳过，不补推也不清理本地记录
      final minPeerVersion = record.module.minPeerVersion;
      if (minPeerVersion != null && !_isPeerVersionSupported(targetDev.guid, minPeerVersion)) {
        continue;
      }
      final payload = await buildPayload(record);
      if (payload.shouldRemove) {
        await _opRecordDao.deleteByIds([record.id]);
        continue;
      }
      await _messageSender.sendToDevice(targetDev.guid, .missingData, {
        'data': payload.data,
        'total': pending.length,
        'seq': i + 1,
      });
    }
  }

  /// 对端握手版本是否满足模块要求；版本未知按不支持处理。
  bool _isPeerVersionSupported(String devId, AppVersion minVersion) {
    final version = _deviceState.registry.getVersion(devId);
    return version != null && version >= minVersion;
  }

  /// 图片记录的正文以文件字节内嵌，返回 null 表示本地文件已丢失。
  Future<Map<String, dynamic>?> _buildHistoryPayload(History history) async {
    final payload = history.toJson();
    if (!history.isImage) {
      return payload;
    }
    final file = File(history.content);
    if (!file.existsSync()) {
      return null;
    }
    payload['content'] = {
      'fileName': file.fileName,
      'data': await file.readAsBytes(),
    };
    return payload;
  }

  /// 构造请求方已安装、但其未同步的来源信息记录，这些记录只用于本次推送，不落库。
  List<OperationRecord> _buildUnsyncedAppInfoRecords(String fromDevId, List<String> syncedAppIds) {
    final appInfos = ref.read(clipboardSourceProvider).value?.appInfos ?? const <AppInfo>[];
    return appInfos
        .where((item) => item.devId == fromDevId && !syncedAppIds.contains(item.appId))
        .map(
          (item) => newOperationRecord(
            _snowflake,
            _baseDevInfo,
            .appInfo,
            .add,
            item.id,
          ),
        )
        .toList();
  }
}
