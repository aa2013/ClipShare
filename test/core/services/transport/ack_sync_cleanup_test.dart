import 'package:clipshare/core/database/app_database.dart';
import 'package:clipshare/core/database/app_database_provider.dart';
import 'package:clipshare/core/services/device/local_device_info.dart';
import 'package:clipshare/core/services/transport/enums/msg_type.dart';
import 'package:clipshare/core/services/transport/message_sender/message_sender_provider.dart';
import 'package:clipshare/core/services/transport/message_sync/ack_sync_consumer_provider.dart';
import 'package:clipshare/core/services/transport/message_sync/message_sync_event.dart';
import 'package:clipshare/core/services/transport/message_sync/message_sync_provider.dart';
import 'package:clipshare/shared/enums/sync_source.dart';
import 'package:clipshare/shared/extensions/platform_extension.dart';
import 'package:clipshare/shared/models/app/version.dart';
import 'package:clipshare/shared/models/history/module.dart';
import 'package:clipshare/shared/models/history/op_method.dart';
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

/// 记录 ackSync 发送入参的消息发送替身。
class _RecordingMessageSender extends MessageSenderNotifier {
  final sent = <(String devId, MsgType key, Map<String, dynamic> data)>[];

  @override
  void build() {}

  @override
  Future<void> sendToDevice(
    String devId,
    MsgType key,
    Map<String, dynamic> data, {
    bool onlyPaired = true,
    AppVersion? peerMinVersion,
  }) async {
    sent.add((devId, key, data));
  }
}

void main() {
  test('发送 ackSync 后清理对应设备残留的 pendingStorageAck 队列', () async {
    final db = AppDatabase(NativeDatabase.memory());
    final sender = _RecordingMessageSender();
    final container = ProviderContainer(
      overrides: [
        appDbProvider.overrideWith((ref) async => db),
        messageSenderProvider.overrideWith(() => sender),
      ],
    );
    addTearDown(() async {
      container.dispose();
      await db.close();
    });
    await container.read(appDbProvider.future);
    container.read(ackSyncConsumerProvider);
    final syncNotifier = container.read(messageSyncProvider.notifier);

    await db.pendingStorageAckDao.add(const PendingStorageAck(opId: 77, targetDevId: 'dev-1'));
    await db.pendingStorageAckDao.add(const PendingStorageAck(opId: 77, targetDevId: 'dev-2'));

    final remote = BaseDeviceInfo(guid: 'dev-1', name: 'remote', type: PlatformType.windows);
    syncNotifier.emitPendingAckFor(
      HistorySyncEvent(
        sender: remote,
        method: OpMethod.add,
        opId: 77,
        time: '2026-12-25 04:00:00',
        source: SyncSource.direct,
        history: emptyHistory(id: 1),
      ),
    );

    for (var i = 0; i < 50 && (await db.pendingStorageAckDao.getByTargetDevId('dev-1')).isNotEmpty; i++) {
      await Future<void>.delayed(const Duration(milliseconds: 10));
    }

    expect(sender.sent, hasLength(1));
    expect(sender.sent.single.$1, 'dev-1');
    expect(sender.sent.single.$2, MsgType.ackSync);
    expect(sender.sent.single.$3, {'id': 77, 'module': Module.history.moduleName});
    expect(await db.pendingStorageAckDao.getByTargetDevId('dev-1'), isEmpty);
    expect(await db.pendingStorageAckDao.getByTargetDevId('dev-2'), hasLength(1));
  });
}

History emptyHistory({required int id}) {
  return History(
    id: id,
    uid: 0,
    time: '2026-12-25 04:00:00',
    content: 'x',
    type: 'Text',
    devId: 'dev-2',
    top: false,
    sync: false,
    size: 1,
  );
}
