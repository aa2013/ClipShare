import 'package:clipshare/core/database/app_database.dart';
import 'package:clipshare/core/database/app_database_provider.dart';
import 'package:clipshare/core/services/clipboard/clipboard_source_provider.dart';
import 'package:clipshare/core/services/device/local_device_info.dart';
import 'package:clipshare/core/services/history/history_event.dart';
import 'package:clipshare/core/services/history/history_recorder_provider.dart';
import 'package:clipshare/core/services/history/history_sync_provider.dart';
import 'package:clipshare/core/services/operation_record/operation_record_cleanup_provider.dart';
import 'package:clipshare/core/services/tag/tag_provider.dart';
import 'package:clipshare/core/services/transport/message_sync/message_sync_event.dart';
import 'package:clipshare/core/services/transport/message_sync/message_sync_provider.dart';
import 'package:clipshare/core/settings/clipboard/clipboard_settings.dart';
import 'package:clipshare/core/settings/clipboard/clipboard_settings_provider.dart';
import 'package:clipshare/shared/enums/history_content_type.dart';
import 'package:clipshare/shared/enums/sync_source.dart';
import 'package:clipshare/shared/extensions/platform_extension.dart';
import 'package:clipshare/shared/models/history/module.dart';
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
  @override
  void build() {}

  @override
  Future<void> deleteHistoryCascade(int id) async {}
}

History _history(int id, {String? ocrText, String content = '/tmp/a.png', bool top = false}) {
  return History(
    id: id,
    uid: 0,
    time: '2026-12-30 10:00:00',
    content: content,
    type: HistoryContentType.image.value,
    devId: 'sender-guid',
    top: top,
    sync: true,
    size: content.length,
    ocrText: ocrText,
  );
}

void main() {
  late AppDatabase db;
  late ProviderContainer container;
  late MessageSyncNotifier syncNotifier;
  late _FakeHistoryRecorder recorder;
  late List<MessageAckSyncEvent> acks;

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    recorder = _FakeHistoryRecorder();
    container = ProviderContainer(
      overrides: [
        appDbProvider.overrideWith((ref) async => db),
        historyRecorderProvider.overrideWith(() => recorder),
        operationRecordCleanupProvider.overrideWith(_FakeOperationRecordCleanup.new),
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
    final sub = syncNotifier.pendingAckEvents.listen(acks.add);
    addTearDown(sub.cancel);
  });

  tearDown(() async {
    container.dispose();
    await db.close();
  });

  /// 发送文字识别事件并等待确认，确保串行队列处理完毕。
  Future<void> emitOcr(HistoryOcrSyncEvent event) async {
    final future = syncNotifier.pendingAckEvents
        .firstWhere((ack) => ack.opId == event.opId)
        .timeout(const Duration(seconds: 5));
    syncNotifier.emitSync(event);
    await future;
  }

  HistoryOcrSyncEvent ocrEvent(int opId, int historyId, String? text) {
    return HistoryOcrSyncEvent(
      sender: _sender,
      method: OpMethod.update,
      opId: opId,
      time: '2026-12-30 10:00:00',
      source: SyncSource.direct,
      historyId: historyId,
      ocrText: text,
    );
  }

  test('应用识别事件只写识别结果列并广播更新', () async {
    await db.historyDao.add(_history(1, top: true));

    await emitOcr(ocrEvent(11, 1, '远端识别结果'));

    final updated = await db.historyDao.getById(1);
    expect(updated?.ocrText, '远端识别结果');
    // 其余列保持本地状态
    expect(updated?.top, isTrue);
    expect(updated?.content, '/tmp/a.png');
    expect(recorder.deltas.single.isUpdate, isTrue);
    expect(acks.whereType<HistoryOcrAckSyncEvent>().map((e) => e.opId), [11]);
  });

  test('空识别文本与缺失记录都只确认不回写', () async {
    await db.historyDao.add(_history(2, ocrText: 'keep', top: true));

    await emitOcr(ocrEvent(21, 2, null));
    await emitOcr(ocrEvent(22, 2, ''));
    await emitOcr(ocrEvent(23, 99, 'ghost'));

    expect((await db.historyDao.getById(2))?.ocrText, 'keep');
    expect(await db.historyDao.getById(99), isNull);
    expect(recorder.deltas, isEmpty);
    expect(acks.map((e) => e.opId), [21, 22, 23]);
  });

  test('历史模块整行更新在远端缺少识别结果时保留本地值', () async {
    await db.historyDao.add(_history(3, ocrText: 'local-ocr', top: true));

    final updateEvent = HistorySyncEvent(
      sender: _sender,
      method: OpMethod.update,
      opId: 31,
      time: '2026-12-30 10:00:00',
      source: SyncSource.direct,
      history: _history(3, content: '/tmp/remote.png'),
    );
    final future = syncNotifier.pendingAckEvents
        .firstWhere((ack) => ack.opId == 31)
        .timeout(const Duration(seconds: 5));
    syncNotifier.emitSync(updateEvent);
    await future;

    final updated = await db.historyDao.getById(3);
    expect(updated?.content, '/tmp/remote.png');
    expect(updated?.ocrText, 'local-ocr');
  });

  test('历史模块整行更新携带识别结果时以远端为准', () async {
    await db.historyDao.add(_history(4, ocrText: 'local-ocr'));

    final updateEvent = HistorySyncEvent(
      sender: _sender,
      method: OpMethod.update,
      opId: 41,
      time: '2026-12-30 10:00:00',
      source: SyncSource.direct,
      history: _history(4, ocrText: 'remote-ocr'),
    );
    final future = syncNotifier.pendingAckEvents
        .firstWhere((ack) => ack.opId == 41)
        .timeout(const Duration(seconds: 5));
    syncNotifier.emitSync(updateEvent);
    await future;

    expect((await db.historyDao.getById(4))?.ocrText, 'remote-ocr');
  });

  test('文字识别确认事件归属 historyOcr 模块', () {
    expect(ocrEvent(51, 1, 'x').module, Module.historyOcr);
  });
}
