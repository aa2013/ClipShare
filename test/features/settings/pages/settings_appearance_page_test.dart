import 'package:clipshare/core/database/app_database.dart';
import 'package:clipshare/core/database/app_database_provider.dart';
import 'package:clipshare/core/settings/material/material_effects_settings_provider.dart';
import 'package:clipshare/core/settings/preference/preference_settings.dart';
import 'package:clipshare/core/settings/preference/preference_settings_provider.dart';
import 'package:clipshare/core/settings/quick/quick_settings.dart';
import 'package:clipshare/core/settings/quick/quick_settings_provider.dart';
import 'package:clipshare/features/settings/enums/settings_section.dart';
import 'package:clipshare/features/settings/pages/level2/settings_appearance_page.dart';
import 'package:clipshare/l10n/gen/app_localizations_en.dart';
import 'package:clipshare/l10n/l10n_global.dart';
import 'package:clipshare/l10n/l10n_provider.dart';
import 'package:clipshare/shared/enums/config_key.dart';
import 'package:clipshare_ui/clipshare_ui.dart';
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  late AppDatabase database;
  late ProviderContainer container;

  setUp(() async {
    l10n = AppLocalizationsEn();
    database = AppDatabase(NativeDatabase.memory());
    container = ProviderContainer(
      overrides: [
        appDbProvider.overrideWith((ref) async => database),
        appLocalizationsProvider.overrideWithValue(AppLocalizationsEn()),
        quickSettingsProvider.overrideWith((ref) => const QuickSettings()),
        preferenceSettingsProvider.overrideWith((ref) async => const PreferenceSettings()),
      ],
    );
    await container.read(appDbProvider.future);
    // 外观页 build 内 requireValue 读取偏好，须等 override 的 Future 完成再 pumpWidget。
    await container.read(preferenceSettingsProvider.future);
  });

  tearDown(() async {
    container.dispose();
    await database.close();
  });

  /// 读取指定设置行右侧的开关。
  CSwitch switchByTitle(WidgetTester tester, String title) {
    final row = find.ancestor(
      of: find.text(title),
      matching: find.byType(CListRow),
    );
    return tester.widget<CSwitch>(
      find.descendant(of: row, matching: find.byType(CSwitch)),
    );
  }

  testWidgets('渐变与毛玻璃开关默认开启，切换后写库并刷新配置', (tester) async {
    await tester.runAsync(
      () => container.read(materialEffectsSettingsProvider.future),
    );
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const MaterialApp(
          home: Scaffold(
            body: SettingsAppearancePage(),
          ),
        ),
      ),
    );
    await tester.pump();

    expect(switchByTitle(tester, 'Gradient Effects').value, isTrue);
    expect(switchByTitle(tester, 'Frosted Glass Effects').value, isTrue);

    final gradientRow = find.ancestor(
      of: find.text('Gradient Effects'),
      matching: find.byType(CListRow),
    );
    await tester.tap(
      find.descendant(of: gradientRow, matching: find.byType(CSwitch)),
    );
    await tester.pump();
    // 提交链含数据库写入与配置刷新，需要真实异步推进。
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 100)),
    );
    await tester.pump();

    final saved = await tester.runAsync(
      () => database.configDao.getConfigByKey(
        ConfigKey.useGradientEffect,
        true,
      ),
    );
    expect(saved, isFalse);
    expect(switchByTitle(tester, 'Gradient Effects').value, isFalse);
    expect(switchByTitle(tester, 'Frosted Glass Effects').value, isTrue);
  });

  testWidgets('外观页主题、渐变与毛玻璃均提供搜索索引', (tester) async {
    await tester.runAsync(
      () => container.read(materialEffectsSettingsProvider.future),
    );
    late List<SettingsSearchItem> items;
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          home: Consumer(
            builder: (context, ref, _) {
              const page = SettingsAppearancePage();
              items = page.buildSearchItems(context, ref);
              return const SizedBox.shrink();
            },
          ),
        ),
      ),
    );

    expect(items.map((item) => item.section), everyElement(SettingsSection.appearance));
    expect(
      items.map((item) => item.title),
      ['Theme', 'Gradient Effects', 'Frosted Glass Effects', 'Tray Menu Style'],
    );
  });

  test('外观分区标题与副标题', () {
    expect(l10n.appearance, 'Appearance');
    expect(SettingsSection.appearance.title, 'Appearance');
    expect(SettingsSection.appearance.subtitle, 'Theme & visual effects');
  });
}
