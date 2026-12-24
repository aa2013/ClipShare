import 'package:clipshare/core/database/app_database.dart';
import 'package:clipshare/core/database/app_database_provider.dart';
import 'package:clipshare/core/database/tables/operation_record.dart';
import 'package:clipshare/core/runtime/snowflake/id_provider.dart';
import 'package:clipshare/core/services/device/local_device_info.dart';
import 'package:clipshare/core/services/device/local_device_info_provider.dart';
import 'package:clipshare/core/services/history/history_event.dart';
import 'package:clipshare/core/services/history/history_recorder_provider.dart';
import 'package:clipshare/core/services/transport/message_sync/sync_push_provider.dart';
import 'package:clipshare/shared/utils/log.dart';
import 'package:clipshare/shared/utils/snowflake.dart';
import 'package:drift/drift.dart' show Value;
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'history_modify_provider.g.dart';

/// 历史记录内容修改服务：写库、登记并推送更新操作、通知列表刷新。
/// 供详情抽屉与小屏修改内容页共用。
@Riverpod(keepAlive: true)
class HistoryModifyNotifier extends _$HistoryModifyNotifier {
  static const tag = 'HistoryModifyNotifier';

  Snowflake get _idGenerator => ref.read(idProvider);

  BaseDeviceInfo get _self => ref.read(localDeviceInfoProvider).requireValue.baseDeviceInfo;

  SyncPushNotifier get _syncPushNotifier => ref.read(syncPushProvider.notifier);

  HistoryRecorderNotifier get _historyRecorder => ref.read(historyRecorderProvider.notifier);

  Future<AppDatabase> get _appDb => ref.read(appDbProvider.future);

  @override
  void build() {}

  /// 用 [content] 覆盖记录内容，字数与更新时间随之一并刷新。
  /// 成功返回更新后的记录，写库失败返回 null。
  Future<History?> modifyContent(History history, String content) async {
    final updated = history.copyWith(
      content: content,
      size: content.length,
      updateTime: Value(DateTime.now().toString()),
    );
    return _persistUpdate(updated);
  }

  /// 将脚本处理后的记录写回数据库，刷新字数与更新时间。
  Future<History?> applyScriptUpdate(History updated) {
    final normalized = updated.copyWith(
      size: updated.content.length,
      updateTime: Value(DateTime.now().toString()),
    );
    return _persistUpdate(normalized);
  }

  /// 写库、登记同步操作并通知历史列表刷新。
  Future<History?> _persistUpdate(History updated) async {
    try {
      final db = await _appDb;
      final cnt = await db.historyDao.updateHistory(updated);
      if (cnt != 1) {
        return null;
      }
      final opRecord = newOperationRecord(
        _idGenerator,
        _self,
        .history,
        .update,
        updated.id.toString(),
      );
      await db.operationRecordDao.add(opRecord);
      await _syncPushNotifier.pushRecord(opRecord);
      _historyRecorder.emitDelta(
        HistoryDeltaEvent(
          history: updated,
          operation: .update,
        ),
      );
      return updated;
    } catch (err, stack) {
      logger.error(tag, err, stack);
      return null;
    }
  }
}
