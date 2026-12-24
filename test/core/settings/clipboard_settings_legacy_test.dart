import 'package:clipshare/core/database/app_database.dart';
import 'package:clipshare/core/database/app_database_provider.dart';
import 'package:clipshare/core/settings/clipboard/clipboard_settings_provider.dart';
import 'package:clipshare/shared/enums/config_key.dart';
import 'package:clipshare_clipboard_listener/enums.dart';
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late AppDatabase db;
  late ProviderContainer container;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    container = ProviderContainer(
      overrides: [
        appDbProvider.overrideWith((ref) async => db),
      ],
    );
  });

  tearDown(() async {
    container.dispose();
    await db.close();
  });

  /// 通过测试 provider 执行共享迁移逻辑，确保配置刷新完成后再断言。
  Future<void> runLegacy(double androidOsVersion, {bool androidPlatform = true}) async {
    final runner = FutureProvider<void>((ref) async {
      await ensureLegacyWorkingMode(ref, androidOsVersion, androidPlatform: androidPlatform);
    });
    await container.read(runner.future);
  }

  test('非 Android 平台不写入默认工作模式', () async {
    await runLegacy(9.0, androidPlatform: false);
    expect(await db.configDao.getConfig(ConfigKey.workingMode.name), isNull);
  });

  test('Android 10 以下未选择工作模式时写入 androidPre10 并刷新配置', () async {
    await runLegacy(9.0);
    expect(
      await db.configDao.getConfig(ConfigKey.workingMode.name),
      EnvironmentType.androidPre10.name,
    );
    expect(
      container.read(clipboardSettingsProvider).requireValue.workingMode,
      EnvironmentType.androidPre10,
    );
  });

  test('Android 10 及以上不写入默认工作模式', () async {
    await runLegacy(10.0);
    expect(await db.configDao.getConfig(ConfigKey.workingMode.name), isNull);
    final settings = await container.read(clipboardSettingsProvider.future);
    expect(settings.workingMode, EnvironmentType.none);
  });

  test('Android 10 以下已有工作模式配置时不覆盖', () async {
    await db.configDao.addOrUpdate(ConfigKey.workingMode, EnvironmentType.shizuku.name);
    await runLegacy(9.0);
    expect(
      await db.configDao.getConfig(ConfigKey.workingMode.name),
      EnvironmentType.shizuku.name,
    );
  });
}
