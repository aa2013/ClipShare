import 'dart:async';

import 'package:clipshare/core/database/app_database.dart';
import 'package:clipshare/core/database/app_database_provider.dart';
import 'package:clipshare/core/services/device/local_device_info_provider.dart';
import 'package:clipshare/core/services/history/history_event.dart';
import 'package:clipshare/core/services/history/history_recorder_provider.dart';
import 'package:clipshare/core/services/transport/message_sync/sync_push_provider.dart';
import 'package:clipshare/features/history/providers/history_modify_provider.dart';
import 'package:clipshare/features/history/providers/history_provider.dart';
import 'package:clipshare/l10n/gen/app_localizations_en.dart';
import 'package:clipshare/l10n/l10n_global.dart';
import 'package:clipshare/shared/models/history/module.dart';
import 'package:clipshare/shared/models/history/op_method.dart';
import 'package:drift/drift.dart' show DatabaseConnection;
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/history_notifier_fakes.dart';

/// 落库的待修改记录 id。
const _recordId = 7;

void main() {
  late AppDatabase db;
  late FakeHistoriesNotifier histories;
  late FakeSyncPushNotifier syncPush;
  late ProviderContainer container;
  late HistoryModifyNotifier notifier;

  /// 取库中的待修改记录。
  Future<History> storedRecord() async {
    final record = await db.historyDao.getById(_recordId);
    return record!;
  }

  setUp(() async {
    l10n = AppLocalizationsEn();
    db = AppDatabase(DatabaseConnection(NativeDatabase.memory()));
    histories = FakeHistoriesNotifier(const []);
    syncPush = FakeSyncPushNotifier();
    container = ProviderContainer(
      overrides: [
        appDbProvider.overrideWith((ref) async => db),
        localDeviceInfoProvider.overrideWith(
          (ref) async => fakeLocalDeviceInfo(),
        ),
        historiesProvider.overrideWith(() => histories),
        syncPushProvider.overrideWith(() => syncPush),
      ],
    );
    // 雪花 id 生成与记录器刷新 latest 依赖本机信息、数据库就绪
    await container.read(localDeviceInfoProvider.future);
    await container.read(appDbProvider.future);
    await db.historyDao.add(
      testHistory(id: _recordId, content: 'old content', size: 11),
    );
    notifier = container.read(historyModifyProvider.notifier);
  });

  tearDown(() async {
    container.dispose();
    await db.close();
  });

  test('写入新内容，字数与更新时间随之刷新，返回更新后的记录', () async {
    final origin = await storedRecord();

    final updated = await notifier.modifyContent(origin, 'new text');

    expect(updated, isNotNull);
    expect(updated!.content, 'new text');
    expect(updated.size, 'new text'.length);
    expect(updated.updateTime, isNotNull);
    expect(updated.updateTime, isNot(origin.updateTime));
    final stored = await storedRecord();
    expect(stored.content, 'new text');
    expect(stored.size, 8);
  });

  test('登记并推送更新操作，经历史事件流通知更新并刷新 latest 缓存', () async {
    await container.read(historyRecorderProvider.future);
    final recorder = container.read(historyRecorderProvider.notifier);
    final origin = await storedRecord();
    final eventFuture = recorder.events.firstWhere((event) => event.isUpdate);

    await notifier.modifyContent(origin, 'new text');
    final delta = await eventFuture.timeout(const Duration(seconds: 5));

    final record = syncPush.pushed.single;
    expect(record.module, Module.history);
    expect(record.method, OpMethod.update);
    expect(record.data, '$_recordId');
    expect(await db.operationRecordDao.getById(record.id), isNotNull);
    expect(delta.history.content, 'new text');
    expect(recorder.latest?.content, 'new text');
  });

  test('记录已不存在时返回 null，不登记操作也不推送', () async {
    await container.read(historyRecorderProvider.future);
    final recorder = container.read(historyRecorderProvider.notifier);
    final ghost = testHistory(id: 99);

    final result = await notifier.modifyContent(ghost, 'x');

    expect(result, isNull);
    expect(syncPush.pushed, isEmpty);
    // 未发生更新时不应有增量事件流入记录器事件流
    HistoryDeltaEvent? event;
    try {
      event = await recorder.events.first.timeout(const Duration(milliseconds: 200));
    } on TimeoutException {
      event = null;
    }
    expect(event, isNull);
  });
}
