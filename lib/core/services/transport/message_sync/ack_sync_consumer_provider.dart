import 'dart:async';

import 'package:clipshare/core/database/app_database.dart';
import 'package:clipshare/core/database/app_database_provider.dart';
import 'package:clipshare/core/database/tables/operation_sync.dart';
import 'package:clipshare/core/services/transport/message_sender/message_sender_provider.dart';
import 'package:clipshare/core/services/transport/message_sync/message_sync_provider.dart';
import 'package:clipshare/shared/utils/log.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'ack_sync_consumer_provider.g.dart';

/// 同步确认的统一收口。
///
/// 出站：本机处理成功的待确认事件在此统一发给对端
/// 入站：对端回传的同步确认在此记录到本地同步记录
@Riverpod(keepAlive: true)
class AckSyncConsumer extends _$AckSyncConsumer {
  static const tag = 'AckSyncConsumer';

  MessageSenderNotifier get _messageSender => ref.read(messageSenderProvider.notifier);

  Future<AppDatabase> get _db => ref.read(appDbProvider.future);

  @override
  void build() {
    final syncNotifier = ref.read(messageSyncProvider.notifier);
    unawaited(_sendPendingAcks(syncNotifier));
    unawaited(_storeIncomingAcks(syncNotifier));
  }

  Future<void> _sendPendingAcks(MessageSyncNotifier syncNotifier) async {
    await for (final event in syncNotifier.pendingAckEvents) {
      final devId = event.sender.guid;
      try {
        await _messageSender.sendToDevice(devId, .ackSync, {
          'id': event.opId,
          'module': event.module.moduleName,
        });
      } catch (err, stack) {
        logger.error(tag, err, stack);
      }
      // 已回传 socket ackSync 后清理同一远端操作残留的存储 ACK 队列
      try {
        final db = await _db;
        await db.pendingStorageAckDao.removeByKey(event.opId, devId);
      } catch (err, stack) {
        logger.warn(tag, 'remove pending storage ack failed. opId=${event.opId}, targetDevId=$devId, err=$err, stack=$stack');
      }
    }
  }

  Future<void> _storeIncomingAcks(MessageSyncNotifier syncNotifier) async {
    await for (final event in syncNotifier.ackSyncEvents) {
      try {
        final db = await _db;
        await db.operationSyncDao.add(
          newOperationSync(opId: event.opId, devId: event.sender.guid),
        );
      } catch (err, stack) {
        logger.error(tag, err, stack);
      }
    }
  }
}
