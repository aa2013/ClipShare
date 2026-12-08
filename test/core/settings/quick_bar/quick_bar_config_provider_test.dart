import 'package:clipshare/core/database/app_database.dart';
import 'package:clipshare/core/database/app_database_provider.dart';
import 'package:clipshare/core/settings/quick_bar/quick_bar_config.dart';
import 'package:clipshare/core/settings/quick_bar/quick_bar_config_provider.dart';
import 'package:clipshare/core/settings/quick_bar/quick_bar_item_config.dart';
import 'package:clipshare/core/settings/quick_bar/quick_bar_tone.dart';
import 'package:clipshare/shared/enums/config_key.dart';
import 'package:drift/drift.dart' show DatabaseConnection;
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('未写入时返回默认配置，写入后读取新配置', () async {
    final db = AppDatabase(DatabaseConnection(NativeDatabase.memory()));
    addTearDown(db.close);
    final container = ProviderContainer(
      overrides: [appDbProvider.overrideWith((ref) async => db)],
    );
    addTearDown(container.dispose);

    final initial = await container.read(quickBarConfigProvider.future);
    expect(initial.toString(), QuickBarConfig.defaults.toString());

    const custom = QuickBarConfig(
      version: 20261208120000,
      items: [
        QuickBarItemConfig.all(),
        QuickBarItemConfig.forTag('work', tone: QuickBarTone.danger),
      ],
    );
    await db.configDao.addOrUpdate(ConfigKey.quickBarConfig, custom.toString());

    final loaded = await container.refresh(quickBarConfigProvider.future);
    expect(loaded.toString(), custom.toString());
  });
}
