import 'package:clipshare/core/database/app_database.dart';
import 'package:clipshare/core/database/app_database_provider.dart';
import 'package:clipshare/core/services/clipboard/ios_pip_provider.dart';
import 'package:clipshare/core/settings/float/float_window_settings_provider.dart';
import 'package:clipshare/shared/enums/config_key.dart';
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

/// 记录画中画启动与停止次数的画中画启动器替身。
class _FakeIosPipLauncher extends IosPipLauncher {
  int startCount = 0;
  int stopCount = 0;

  @override
  Future<bool> start() async {
    startCount++;
    return true;
  }

  @override
  Future<bool> stop() async {
    stopCount++;
    return true;
  }
}

void main() {
  late AppDatabase db;
  late ProviderContainer container;
  late _FakeIosPipLauncher launcher;

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    launcher = _FakeIosPipLauncher();
    container = ProviderContainer(
      overrides: [
        appDbProvider.overrideWith((ref) async => db),
        iosPipLauncherProvider.overrideWithValue(launcher),
      ],
    );
    await container.read(appDbProvider.future);
  });

  tearDown(() async {
    container.dispose();
    await db.close();
  });

  /// 按指定平台标记执行 iOS 启动画中画恢复流程并等待完成。
  Future<void> runRestore({bool iosPlatform = true}) async {
    final runner = FutureProvider<void>((ref) async {
      await restoreIosPipOnStartup(ref, iosPlatform: iosPlatform);
    });
    await container.read(runner.future);
  }

  test('iOS 启用画中画时启动流程恢复画中画悬浮窗', () async {
    await db.configDao.addOrUpdate(ConfigKey.enablePIP, 'true');
    await container.read(floatWindowSettingsProvider.future);

    await runRestore();

    expect(launcher.startCount, 1);
    expect(launcher.stopCount, 0);
  });

  test('iOS 未启用画中画时启动流程不启动画中画', () async {
    await container.read(floatWindowSettingsProvider.future);

    await runRestore();

    expect(launcher.startCount, 0);
  });

  test('非 iOS 平台启用画中画时启动流程不启动画中画', () async {
    await db.configDao.addOrUpdate(ConfigKey.enablePIP, 'true');
    await container.read(floatWindowSettingsProvider.future);

    await runRestore(iosPlatform: false);

    expect(launcher.startCount, 0);
  });
}
