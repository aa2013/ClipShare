import 'package:clipshare/core/database/app_database.dart';
import 'package:clipshare/core/database/app_database_provider.dart';
import 'package:clipshare/core/settings/material/material_effects_settings_provider.dart';
import 'package:clipshare/shared/enums/config_key.dart';
import 'package:drift/drift.dart' show DatabaseConnection;
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('未写入时两项默认开启，写入后按配置读取', () async {
    final db = AppDatabase(DatabaseConnection(NativeDatabase.memory()));
    addTearDown(db.close);
    final container = ProviderContainer(
      overrides: [appDbProvider.overrideWith((ref) async => db)],
    );
    addTearDown(container.dispose);

    final initial = await container.read(materialEffectsSettingsProvider.future);
    expect(initial.useBlur, isTrue);
    expect(initial.useGradient, isTrue);

    await db.configDao.addOrUpdate(ConfigKey.useBlurEffect, 'false');
    await db.configDao.addOrUpdate(ConfigKey.useGradientEffect, 'false');

    final loaded = await container.refresh(materialEffectsSettingsProvider.future);
    expect(loaded.useBlur, isFalse);
    expect(loaded.useGradient, isFalse);
  });
}
