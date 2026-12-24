import 'package:clipshare/core/database/dao/operation_record_dao.dart';
import 'package:clipshare/core/services/transport/models/message_data.dart';
import 'package:clipshare/shared/enums/sync_source.dart';

import 'storage_sync_record.dart';
import 'sync_receive_dispatcher_provider.dart';

/// 应用一条存储同步数据并在业务落库成功后写入已消费游标记录。
///
/// 返回 true 表示业务处理成功且游标已写入，调用方随后发送存储 ACK 并推进进度；
/// 处理失败或载荷不可识别时返回 false，不写游标也不触发存储 ACK。
Future<bool> applyStorageSyncWithCursor({
  required SyncReceiveDispatcher dispatcher,
  required OperationRecordDao opRecordDao,
  required MessageData message,
  required Map<String, dynamic> syncData,
  required SyncSource source,
}) async {
  final applied = await dispatcher.handleSyncAndWait(message, source: source);
  if (!applied) {
    return false;
  }
  await opRecordDao.add(storageSyncRecordFromMap(syncData));
  return true;
}
