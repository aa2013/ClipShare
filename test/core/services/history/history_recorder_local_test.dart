import 'package:clipshare/core/database/app_database.dart';
import 'package:clipshare/core/database/app_database_provider.dart';
import 'package:clipshare/core/runtime/snowflake/id_provider.dart';
import 'package:clipshare/core/services/history/history_recorder_provider.dart';
import 'package:clipshare/core/services/transport/message_sync/sync_push_provider.dart';
import 'package:clipshare/core/settings/clipboard/clipboard_settings.dart';
import 'package:clipshare/core/settings/clipboard/clipboard_settings_provider.dart';
import 'package:clipshare/shared/enums/history_content_type.dart';
import 'package:clipshare/shared/utils/snowflake.dart';
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/history_notifier_fakes.dart';

void main() {
  test('recordLocal 写入非同步记录并广播非同步来源事件且不推送', () async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final syncPush = FakeSyncPushNotifier();
    final container = ProviderContainer(
      overrides: [
        appDbProvider.overrideWith((ref) async => db),
        idProvider.overrideWith((ref) => Snowflake(1)),
        clipboardSettingsProvider.overrideWith((ref) async => const ClipboardSettings()),
        syncPushProvider.overrideWith(() => syncPush),
      ],
    );
    addTearDown(container.dispose);
    await container.read(appDbProvider.future);
    await container.read(clipboardSettingsProvider.future);
    await container.read(historyRecorderProvider.future);
    final recorder = container.read(historyRecorderProvider.notifier);

    final eventsFuture = recorder.events.first;
    final history = History(
      id: 1001,
      uid: 0,
      time: '2026-12-24 18:00:00',
      content: '/tmp/a.txt',
      type: HistoryContentType.file.value,
      devId: 'self',
      top: false,
      sync: false,
      size: 12,
    );
    await recorder.recordLocal(history);
    final event = await eventsFuture.timeout(const Duration(seconds: 5));

    expect(event.history.id, history.id);
    expect(event.fromSync, isFalse);
    expect(recorder.latest?.id, history.id);
    final saved = await db.historyDao.getLatestHistory();
    expect(saved?.sync, isFalse);
    expect(await db.select(db.operationRecords).get(), isEmpty);
    expect(syncPush.pushed, isEmpty);
  });
}
