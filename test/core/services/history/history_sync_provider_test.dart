import 'package:clipshare/core/database/app_database.dart';
import 'package:clipshare/core/database/app_database_provider.dart';
import 'package:clipshare/core/extensions/ref_extension.dart';
import 'package:clipshare/core/services/device/local_device_info.dart';
import 'package:clipshare/core/services/history/history_event.dart';
import 'package:clipshare/core/services/history/history_recorder_provider.dart';
import 'package:clipshare/core/services/clipboard/clipboard_source_provider.dart';
import 'package:clipshare/core/services/history/history_sync_provider.dart';
import 'package:clipshare/core/services/operation_record/operation_record_cleanup_provider.dart';
import 'package:clipshare/core/services/transport/message_sync/message_sync_event.dart';
import 'package:clipshare/core/services/tag/tag_provider.dart';
import 'package:clipshare/core/services/transport/message_sync/message_sync_provider.dart';
import 'package:clipshare/core/settings/clipboard/clipboard_settings.dart';
import 'package:clipshare/core/settings/clipboard/clipboard_settings_provider.dart';
import 'package:clipshare/shared/enums/history_content_type.dart';
import 'package:clipshare/shared/enums/sync_source.dart';
import 'package:clipshare/shared/extensions/platform_extension.dart';
import 'package:clipshare/shared/models/history/op_method.dart';
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/history_notifier_fakes.dart';

final _sender = BaseDeviceInfo(
  guid: 'sender-guid',
  name: 'sender',
  type: PlatformType.windows,
);

class _FakeHistoryRecorder extends HistoryRecorderNotifier {
  final deltas = <HistoryDeltaEvent>[];

  @override
  Future<void> build() async {}

  @override
  void emitDelta(HistoryDeltaEvent event) {
    deltas.add(event);
  }
}

class _FakeOperationRecordCleanup extends OperationRecordCleanup {
  final deletedHistoryIds = <int>[];

  @override
  void build() {}

  @override
  Future<void> deleteHistoryCascade(int id) async {
    deletedHistoryIds.add(id);
    await ref.historyDao.deleteByCascade(id);
  }
}

void main() {
  late AppDatabase db;
  late ProviderContainer container;
  late MessageSyncNotifier syncNotifier;
  late _FakeHistoryRecorder recorder;
  late _FakeOperationRecordCleanup cleanup;
  late List<MessageAckSyncEvent> acks;

  History buildHistory(int id, String content, {bool sync = true, bool top = false}) {
    return History(
      id: id,
      uid: 0,
      time: '2026-12-24 18:00:00',
      content: content,
      type: HistoryContentType.text.value,
      devId: 'sender-guid',
      top: top,
      sync: sync,
      size: content.length,
    );
  }

  HistorySyncEvent buildEvent({
    required int opId,
    required OpMethod method,
    required History history,
  }) {
    return HistorySyncEvent(
      sender: _sender,
      method: method,
      opId: opId,
      time: history.time,
      source: SyncSource.direct,
      history: history,
    );
  }

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    recorder = _FakeHistoryRecorder();
    cleanup = _FakeOperationRecordCleanup();
    container = ProviderContainer(
      overrides: [
        appDbProvider.overrideWith((ref) async => db),
        historyRecorderProvider.overrideWith(() => recorder),
        operationRecordCleanupProvider.overrideWith(() => cleanup),
        clipboardSettingsProvider.overrideWith((ref) async => const ClipboardSettings()),
        clipboardSourceProvider.overrideWith(FakeClipboardSourceNotifier.new),
        tagProvider.overrideWith(FakeTagNotifier.new),
      ],
    );
    await container.read(appDbProvider.future);
    await container.read(clipboardSettingsProvider.future);
    await container.read(clipboardSourceProvider.future);
    await container.read(tagProvider.future);
    await container.read(historyRecorderProvider.future);
    container.read(historySyncProvider);
    syncNotifier = container.read(messageSyncProvider.notifier);
    acks = <MessageAckSyncEvent>[];
    final ackStreamSub = syncNotifier.pendingAckEvents.listen(acks.add);
    addTearDown(ackStreamSub.cancel);
  });

  tearDown(() async {
    container.dispose();
    await db.close();
  });

  /// 发送事件并等待对应 opId 的 ACK 到达，确保串行队列中此前的消息均已处理完毕。
  Future<void> emitAndWaitAck(HistorySyncEvent event) async {
    final future = syncNotifier.pendingAckEvents
        .firstWhere((ack) => ack.opId == event.opId)
        .timeout(const Duration(seconds: 5));
    syncNotifier.emitSync(event);
    await future;
  }

  test('删除同步返回 ACK 并执行级联清理', () async {
    final existing = buildHistory(1, 'to-delete', sync: true);
    await db.historyDao.add(existing);

    await emitAndWaitAck(
      buildEvent(opId: 101, method: OpMethod.delete, history: existing),
    );
    // 对本地已不存在的记录再次删除同样应确认
    await emitAndWaitAck(
      buildEvent(opId: 102, method: OpMethod.delete, history: existing),
    );

    expect(await db.historyDao.getById(1), isNull);
    expect(cleanup.deletedHistoryIds, [1, 1]);
    expect(acks.whereType<HistoryAckSyncEvent>().map((e) => e.opId), [101, 102]);
    expect(recorder.deltas.where((d) => d.isDelete), hasLength(2));
  });

  test('重复新增与目标缺失的更新返回 ACK 且不覆盖本地数据', () async {
    final local = buildHistory(2, 'local-newer', sync: false, top: true);
    await db.historyDao.add(local);

    await emitAndWaitAck(
      buildEvent(opId: 201, method: OpMethod.add, history: buildHistory(2, 'duplicate-remote')),
    );
    await emitAndWaitAck(
      buildEvent(opId: 202, method: OpMethod.update, history: buildHistory(99, 'ghost-update')),
    );
    final afterIgnored = await db.historyDao.getById(2);
    expect(afterIgnored?.content, 'local-newer');
    expect(afterIgnored?.top, isTrue);

    await emitAndWaitAck(
      buildEvent(opId: 203, method: OpMethod.update, history: buildHistory(2, 'valid-update')),
    );
    final row2 = await db.historyDao.getById(2);
    expect(row2?.content, 'valid-update');
    expect(row2?.sync, isTrue);
    expect(await db.historyDao.getById(99), isNull);
    expect(acks.whereType<HistoryAckSyncEvent>().map((e) => e.opId), [201, 202, 203]);
  });

  test('unknown 操作不写入不删除也不回 ACK', () async {
    final local = buildHistory(3, 'keep-me');
    await db.historyDao.add(local);

    syncNotifier.emitSync(
      buildEvent(opId: 301, method: OpMethod.unknown, history: buildHistory(3, 'hacked')),
    );
    syncNotifier.emitSync(
      buildEvent(opId: 302, method: OpMethod.unknown, history: local),
    );
    await emitAndWaitAck(
      buildEvent(opId: 303, method: OpMethod.add, history: buildHistory(4, 'probe')),
    );

    expect((await db.historyDao.getById(3))?.content, 'keep-me');
    expect(await db.historyDao.getById(4), isNotNull);
    expect(cleanup.deletedHistoryIds, isEmpty);
    expect(acks.whereType<HistoryAckSyncEvent>().map((e) => e.opId), [303]);
  });
}
