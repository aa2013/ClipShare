import 'package:clipshare/core/database/app_database.dart';
import 'package:clipshare/core/database/app_database_provider.dart';
import 'package:clipshare/core/services/device/local_device_info_provider.dart';
import 'package:clipshare/core/services/tag/tag_provider.dart';
import 'package:clipshare/core/services/transport/message_sync/sync_push_provider.dart';
import 'package:clipshare/features/history/providers/history_provider.dart';
import 'package:clipshare/features/tags/providers/tag_edit_controller.dart';
import 'package:clipshare/l10n/gen/app_localizations_en.dart';
import 'package:clipshare/l10n/l10n_global.dart';
import 'package:drift/drift.dart' show DatabaseConnection;
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/history_notifier_fakes.dart';

void main() {
  late AppDatabase db;
  late FakeHistoriesNotifier histories;
  late FakeSyncPushNotifier syncPush;
  late ProviderContainer container;

  setUp(() async {
    l10n = AppLocalizationsEn();
    db = AppDatabase(DatabaseConnection(NativeDatabase.memory()));
    histories = FakeHistoriesNotifier(const []);
    syncPush = FakeSyncPushNotifier();
    container = ProviderContainer(
      overrides: [
        appDbProvider.overrideWith((ref) async => db),
        localDeviceInfoProvider.overrideWith((ref) async => fakeLocalDeviceInfo()),
        historiesProvider.overrideWith(() => histories),
        syncPushProvider.overrideWith(() => syncPush),
      ],
    );
    await container.read(appDbProvider.future);
    await container.read(localDeviceInfoProvider.future);
    await container.read(tagProvider.future);
    await db.historyDao.add(testHistory(id: 1, content: 'hello'));
  });

  tearDown(() async {
    container.dispose();
    await db.close();
  });

  test('标签保存增删后补发对应历史的 update 增量', () async {
    final subscription = container.listen(
      tagEditControllerProvider(1),
      (_, __) {},
      fireImmediately: true,
    );
    addTearDown(subscription.close);
    await container.read(tagEditControllerProvider(1).future);
    final controller = container.read(tagEditControllerProvider(1).notifier);

    expect(await controller.saveSelection({'工作'}), isTrue);
    expect(histories.deltas, hasLength(1));
    final added = histories.deltas.single;
    expect(added.history.id, 1);
    expect(added.isUpdate, isTrue);

    expect(await controller.saveSelection(<String>{}), isTrue);
    expect(histories.deltas, hasLength(2));
    final removed = histories.deltas.last;
    expect(removed.history.id, 1);
    expect(removed.isUpdate, isTrue);
  });

  test('标签选择未变化时不补发历史增量', () async {
    final subscription = container.listen(
      tagEditControllerProvider(1),
      (_, __) {},
      fireImmediately: true,
    );
    addTearDown(subscription.close);
    await container.read(tagEditControllerProvider(1).future);
    final controller = container.read(tagEditControllerProvider(1).notifier);

    expect(await controller.saveSelection(<String>{}), isTrue);
    expect(histories.deltas, isEmpty);
  });
}
