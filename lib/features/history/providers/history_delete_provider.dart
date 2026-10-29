import 'dart:io';

import 'package:clipshare/core/constants/platform_constants.dart';
import 'package:clipshare/core/database/app_database.dart';
import 'package:clipshare/core/database/app_database_provider.dart';
import 'package:clipshare/core/database/extensions/history_extension.dart';
import 'package:clipshare/core/database/tables/operation_record.dart';
import 'package:clipshare/core/platform/channels/android/android_channel_provider.dart';
import 'package:clipshare/core/runtime/snowflake/id_provider.dart';
import 'package:clipshare/core/services/device/local_device_info.dart';
import 'package:clipshare/core/services/device/local_device_info_provider.dart';
import 'package:clipshare/core/services/history/history_event.dart';
import 'package:clipshare/core/services/history/history_recorder_provider.dart';
import 'package:clipshare/core/services/operation_record/operation_record_cleanup_provider.dart';
import 'package:clipshare/core/services/transport/message_sync/sync_push_provider.dart';
import 'package:clipshare/shared/models/module.dart';
import 'package:clipshare/shared/models/op_method.dart';
import 'package:clipshare/shared/utils/log.dart';
import 'package:clipshare/shared/utils/snowflake.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'history_delete_provider.g.dart';

/// 是否允许随记录一并删除本地文件。
///
/// 图片记录的 content 是本机副本，恒可删除；文件记录的 content 在发送端指向
/// 用户选中的源文件，删除会造成数据丢失，仅接收端可删。
/// [selfDevId] 为本机设备 id，用于区分该记录是本机发送还是接收。
bool canDeleteHistoryLocalFile(History history, String selfDevId) {
  if (history.isImage) {
    return true;
  }
  if (!history.isFile) {
    return false;
  }
  return history.devId != selfDevId;
}

/// 历史记录删除服务：级联删除记录、同步删除操作并可选清理本地文件。
/// 供历史列表与文件传输页的历史记录列表共用。
@Riverpod(keepAlive: true)
class HistoryDeleteNotifier extends _$HistoryDeleteNotifier {
  static const tag = 'HistoryDeleteNotifier';

  Snowflake get _idGenerator => ref.read(idProvider);

  BaseDeviceInfo get _self => ref.read(localDeviceInfoProvider).requireValue.baseDeviceInfo;

  SyncPushNotifier get _syncPushNotifier => ref.read(syncPushProvider.notifier);

  AndroidChannelNotifier get _androidChannel => ref.read(androidChannelProvider.notifier);

  Future<AppDatabase> get _appDb => ref.read(appDbProvider.future);

  OperationRecordCleanup get _cleanup => ref.read(operationRecordCleanupProvider.notifier);

  HistoryRecorderNotifier get _historyRecorder => ref.read(historyRecorderProvider.notifier);

  @override
  void build() {}

  /// 删除单条历史记录。
  /// [deleteFile] 连带删除本地文件，实际是否可删由 [canDeleteHistoryLocalFile] 判定。
  /// [onlyDeleteLocal] 为 true 时不产生同步删除记录。
  /// 文件类型记录始终只在本地删除，不写操作记录也不推送，两端记录相互独立。
  /// 返回是否删除成功。
  Future<bool> delete(
    History history, {
    bool deleteFile = false,
    bool onlyDeleteLocal = false,
  }) async {
    try {
      final db = await _appDb;
      final self = _self;
      // 级联删除并清理云端存储、回收无引用的来源数据
      await _cleanup.deleteHistoryCascade(history.id);
      // 通知事件流，让主历史列表与文件历史列表移除该记录
      _historyRecorder.emitDelta(
        HistoryDeltaEvent(
          history: history,
          operation: OpMethod.delete,
        ),
      );
      // 文件记录的 add 从不参与同步，delete 同样不参与，避免两端同 id 记录被连带删除
      if (!onlyDeleteLocal && !history.isFile) {
        final opRecord = newOperationRecord(
          _idGenerator,
          self,
          Module.history,
          OpMethod.delete,
          history.id,
        );
        await db.operationRecordDao.add(opRecord);
        await _syncPushNotifier.pushRecord(opRecord);
      }
      if (deleteFile && canDeleteHistoryLocalFile(history, self.guid)) {
        final path = history.content;
        final file = File(path);
        if (await file.exists()) {
          await file.delete();
          if (history.isImage && isAndroid) {
            _androidChannel.notifyMediaScan(path);
          }
        }
      }
      return true;
    } catch (err, stack) {
      logger.error(tag, err, stack);
      return false;
    }
  }
}
