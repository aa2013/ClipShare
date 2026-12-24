import 'dart:async';

import 'package:clipshare/core/database/app_database.dart';
import 'package:clipshare/core/database/app_database_provider.dart';
import 'package:clipshare/core/database/tables/operation_record.dart';
import 'package:clipshare/core/services/history/history_event.dart';
import 'package:clipshare/core/services/history/history_recorder_provider.dart';
import 'package:clipshare/core/services/history/history_sync_provider.dart';
import 'package:clipshare/core/services/operation_record/operation_record_cleanup_provider.dart';
import 'package:clipshare/core/services/transport/message_sync/message_sync_event.dart';
import 'package:clipshare/core/services/transport/message_sync/message_sync_provider.dart';
import 'package:clipshare/core/services/transport/message_sync/storage_sync_apply.dart';
import 'package:clipshare/core/services/transport/message_sync/sync_receive_dispatcher_provider.dart';
import 'package:clipshare/core/services/tag/tag_provider.dart';
import 'package:clipshare/core/services/transport/models/message_data.dart';
import 'package:clipshare/core/services/clipboard/clipboard_source_provider.dart';
import 'package:clipshare/core/services/device/local_device_info.dart';
import 'package:clipshare/core/settings/clipboard/clipboard_settings.dart';
import 'package:clipshare/core/settings/clipboard/clipboard_settings_provider.dart';
import 'package:clipshare/shared/enums/history_content_type.dart';
import 'package:clipshare/shared/enums/sync_source.dart';
import 'package:clipshare/shared/extensions/platform_extension.dart';
import 'package:clipshare/shared/models/history/module.dart';
import 'package:clipshare/shared/models/history/op_method.dart';
import 'package:clipshare/shared/utils/snowflake.dart';
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../../helpers/history_notifier_fakes.dart';

final _sender = BaseDeviceInfo(
  guid: 'remote-dev',
  name: 'remote',
  type: PlatformType.windows,
);

class _FakeHistoryRecorder extends HistoryRecorderNotifier {
  @override
  Future<void> build() async {}

  @override
  void emitDelta(HistoryDeltaEvent event) {}
}

class _FakeOperationRecordCleanup extends OperationRecordCleanup {
  @override
  void build() {}

  @override
  Future<void> deleteHistoryCascade(int id) async {}
}

MessageData _historyMessage({
  required int opId,
  required int historyId,
  required String content,
  OpMethod method = OpMethod.add,
}) {
  final history = History(
    id: historyId,
    uid: 0,
    time: '2026-12-24 18:30:00',
    content: content,
    type: HistoryContentType.text.value,
    devId: 'remote-dev',
    top: false,
    sync: false,
    size: content.length,
  );
  final record = newOperationRecord(
    Snowflake(opId),
    _sender,
    Module.history,
    method,
    history.toJson(),
  );
  return MessageData(send: _sender, key: .sync, data: record.copyWith(id: opId).toJson());
}

void main() {
  late AppDatabase db;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
  });

  tearDown(() async {
    await db.close();
  });

  /// 构建并预热完整业务容器，确保同步新增历史读取剪贴板配置与来源/标签依赖时已就绪。
  Future<ProviderContainer> buildFullContainer() async {
    final container = ProviderContainer(
      overrides: [
        appDbProvider.overrideWith((ref) async => db),
        historyRecorderProvider.overrideWith(_FakeHistoryRecorder.new),
        operationRecordCleanupProvider.overrideWith(_FakeOperationRecordCleanup.new),
        clipboardSettingsProvider.overrideWith((ref) async => const ClipboardSettings()),
        clipboardSourceProvider.overrideWith(FakeClipboardSourceNotifier.new),
        tagProvider.overrideWith(FakeTagNotifier.new),
      ],
    );
    addTearDown(container.dispose);
    await container.read(appDbProvider.future);
    await container.read(clipboardSettingsProvider.future);
    await container.read(clipboardSourceProvider.future);
    await container.read(tagProvider.future);
    return container;
  }

  test('存储同步等待业务落库成功后才写游标且不发送 socket ACK', () async {
    final container = await buildFullContainer();
    await container.read(appDbProvider.future);
    container.read(historySyncProvider);
    final dispatcher = container.read(syncReceiveDispatcherProvider.notifier);
    final syncNotifier = container.read(messageSyncProvider.notifier);
    final pendingAcks = <MessageAckSyncEvent>[];
    final sub = syncNotifier.pendingAckEvents.listen(pendingAcks.add);
    addTearDown(sub.cancel);

    final msg = _historyMessage(opId: 5001, historyId: 11, content: 'from-storage');
    final ok = await applyStorageSyncWithCursor(
      dispatcher: dispatcher,
      opRecordDao: db.operationRecordDao,
      message: msg,
      syncData: msg.data,
      source: SyncSource.storage,
    );

    expect(ok, isTrue);
    final saved = await db.historyDao.getById(11);
    expect(saved?.content, 'from-storage');
    expect(saved?.sync, isTrue);
    final cursor = await db.operationRecordDao.getById(5001);
    expect(cursor, isNotNull);
    expect(cursor?.storageSync, isTrue);
    await Future<void>.delayed(const Duration(milliseconds: 30));
    expect(pendingAcks, isEmpty);
  });

  test('业务处理未完成前 applyStorageSyncWithCursor 不返回也不写游标', () async {
    final container = ProviderContainer(
      overrides: [
        appDbProvider.overrideWith((ref) async => db),
      ],
    );
    addTearDown(container.dispose);
    await container.read(appDbProvider.future);
    final syncNotifier = container.read(messageSyncProvider.notifier);
    container.read(syncReceiveDispatcherProvider);
    final dispatcher = container.read(syncReceiveDispatcherProvider.notifier);

    final gate = Completer<void>();
    var listenerSawEvent = false;
    final sub = syncNotifier.syncEvents.listen((event) async {
      listenerSawEvent = true;
      await gate.future;
      syncNotifier.completeSync(event, true);
    });
    addTearDown(sub.cancel);

    final msg = _historyMessage(opId: 5002, historyId: 12, content: 'delayed');
    var finished = false;
    final future = applyStorageSyncWithCursor(
      dispatcher: dispatcher,
      opRecordDao: db.operationRecordDao,
      message: msg,
      syncData: msg.data,
      source: SyncSource.storageMissing,
    ).then((value) {
      finished = true;
      return value;
    });

    await Future<void>.delayed(const Duration(milliseconds: 50));
    expect(listenerSawEvent, isTrue);
    expect(finished, isFalse);
    expect(await db.operationRecordDao.getById(5002), isNull);

    gate.complete();
    expect(await future, isTrue);
    expect(await db.operationRecordDao.getById(5002), isNotNull);
  });

  test('载荷不可识别或业务处理失败时不写游标也不回 socket ACK', () async {
    final container = await buildFullContainer();
    await container.read(appDbProvider.future);
    container.read(historySyncProvider);
    final dispatcher = container.read(syncReceiveDispatcherProvider.notifier);
    final syncNotifier = container.read(messageSyncProvider.notifier);
    final pendingAcks = <MessageAckSyncEvent>[];
    final sub = syncNotifier.pendingAckEvents.listen(pendingAcks.add);
    addTearDown(sub.cancel);

    final unknownMethodMsg = _historyMessage(
      opId: 5003,
      historyId: 13,
      content: 'unknown-method',
      method: OpMethod.unknown,
    );
    expect(
      await applyStorageSyncWithCursor(
        dispatcher: dispatcher,
        opRecordDao: db.operationRecordDao,
        message: unknownMethodMsg,
        syncData: unknownMethodMsg.data,
        source: SyncSource.storage,
      ),
      isFalse,
    );

    // 本地不存在的历史置顶事件：解析可通过但业务更新 0 行，按业务失败处理
    final failMap = newOperationRecord(
      Snowflake(1),
      _sender,
      Module.historyTop,
      OpMethod.update,
      {'id': 99999, 'top': true},
    ).copyWith(id: 5004).toJson();
    final failMsg = MessageData(send: _sender, key: .sync, data: failMap);
    expect(
      await applyStorageSyncWithCursor(
        dispatcher: dispatcher,
        opRecordDao: db.operationRecordDao,
        message: failMsg,
        syncData: failMap,
        source: SyncSource.storage,
      ),
      isFalse,
    );

    expect(await db.historyDao.getById(13), isNull);
    expect(await db.operationRecordDao.getById(5003), isNull);
    expect(await db.operationRecordDao.getById(5004), isNull);
    await Future<void>.delayed(const Duration(milliseconds: 30));
    expect(pendingAcks, isEmpty);
  });

  test('直连同步仍走原有 socket ACK 且不写存储游标', () async {
    final container = await buildFullContainer();
    await container.read(appDbProvider.future);
    container.read(historySyncProvider);
    final dispatcher = container.read(syncReceiveDispatcherProvider.notifier);
    final syncNotifier = container.read(messageSyncProvider.notifier);
    final ackFuture = syncNotifier.pendingAckEvents
        .firstWhere((e) => e.opId == 5005)
        .timeout(const Duration(seconds: 5));

    dispatcher.handleSync(
      _historyMessage(opId: 5005, historyId: 14, content: 'direct'),
      source: SyncSource.direct,
    );
    await ackFuture;

    expect(await db.historyDao.getById(14), isNotNull);
    expect(await db.operationRecordDao.getById(5005), isNull);
  });
}
