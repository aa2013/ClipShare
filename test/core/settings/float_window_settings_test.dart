import 'package:clipshare/core/database/app_database.dart';
import 'package:clipshare/core/database/app_database_provider.dart';
import 'package:clipshare/core/settings/float/float_window_settings.dart';
import 'package:clipshare/core/settings/float/float_window_settings_provider.dart';
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('未配置悬浮窗锁定时默认锁定位置', () async {
    final db = AppDatabase(NativeDatabase.memory());
    final container = ProviderContainer(
      overrides: [
        appDbProvider.overrideWith((ref) async => db),
      ],
    );
    addTearDown(() async {
      container.dispose();
      await db.close();
    });

    final settings = await container.read(floatWindowSettingsProvider.future);
    expect(settings.lockHistoryFloatLoc, isTrue);
    expect(const FloatWindowSettings().lockHistoryFloatLoc, isTrue);
  });
}
