import 'package:clipshare/core/constants/platform_constants.dart';
import 'package:clipshare/core/database/app_database.dart';
import 'package:clipshare/core/database/app_database_provider.dart';
import 'package:clipshare/core/settings/material/material_effects_settings_provider.dart';
import 'package:clipshare/core/settings/preference/appearance_settings_provider.dart';
import 'package:clipshare/core/settings/preference/preference_settings_provider.dart';
import 'package:clipshare/features/settings/enums/settings_search_key.dart';
import 'package:clipshare/features/settings/enums/settings_section.dart';
import 'package:clipshare/features/settings/pages/level2/settings_appearance_preference_page.dart';
import 'package:clipshare/features/settings/widgets/card/setting_card.dart';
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
        // 开机启动检测依赖平台插件，测试中固定为关闭。
        appLaunchAtStartupProvider.overrideWith((ref) async => false),
      ],
    );
    await container.read(appDbProvider.future);
    // 合并页 build 内 requireValue 读取各配置，须等 override 的 Future 完成再 pumpWidget。
    await container.read(preferenceSettingsProvider.future);
    await container.read(appThemeProvider.future);
    await container.read(languageProvider.future);
    await container.read(startMiniProvider.future);
    await container.read(appLaunchAtStartupProvider.future);
    await container.read(materialEffectsSettingsProvider.future);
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
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const MaterialApp(
          home: Scaffold(
            body: SettingsAppearancePreferencePage(),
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

  testWidgets('外观与偏好页主题、渐变与毛玻璃均提供搜索索引', (tester) async {
    late List<SettingsSearchItem> items;
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          home: Consumer(
            builder: (context, ref, _) {
              const page = SettingsAppearancePreferencePage();
              items = page.buildSearchItems(context, ref);
              return const SizedBox.shrink();
            },
          ),
        ),
      ),
    );

    expect(items.map((item) => item.section), everyElement(SettingsSection.appearancePreference));
    expect(
      items.map((item) => item.title),
      containsAll(['Theme', 'Gradient Effects', 'Frosted Glass Effects', 'Tray Menu Style']),
    );
    final languageItem = items.firstWhere((item) => item.searchKeys.contains(SettingsSearchKey.language));
    expect(
      languageItem.searchAliases,
      containsAll(['English', '简体中文', 'en_US', 'zh_CN', 'auto']),
    );
    expect(languageItem.matches('english'), isTrue);
    expect(languageItem.matches('简体'), isTrue);
    expect(languageItem.matches('en_US'), isTrue);
  });

  test('外观与偏好分区标题与副标题', () {
    expect(SettingsSection.appearancePreference.title, 'Appearance & Preferences');
    expect(SettingsSection.appearancePreference.subtitle, 'Theme, language & window behavior');
  });

  testWidgets('外观与偏好页：快捷栏浮层宽度自适应默认关闭且仅移动端展示', (tester) async {
    late SettingCard<bool> card;
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          home: Consumer(
            builder: (context, ref, child) {
              // 直接检查完整条目集合，包含被当前平台隐藏的设置。
              final cards = const SettingsAppearancePreferencePage()
                  .buildSettingEntries(context, ref)
                  .whereType<SettingCard<bool>>();
              card = cards.firstWhere(
                (item) => item.searchKeys.contains(SettingsSearchKey.quickBarOverlayAutoWidth),
              );
              return const SizedBox();
            },
          ),
        ),
      ),
    );

    expect(
      card.searchKeys,
      [SettingsSearchKey.quickBarOverlayAutoWidth, SettingsSearchKey.quickBarOverlayAutoWidthDesc],
    );
    expect(card.value, isFalse);
    expect((card.title as Text).data, l10n.quickBarOverlayAutoWidth);
    expect((card.description! as Text).data, l10n.quickBarOverlayAutoWidthDesc);
    // 仅移动端展示，桌面端隐藏。
    expect(card.show!(card.value), isMobile);
  });

  testWidgets('外观与偏好页：开启快捷栏浮层宽度自适应后写库并刷新配置', (tester) async {
    late SettingCard<bool> card;
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          home: Consumer(
            builder: (context, ref, child) {
              final cards = const SettingsAppearancePreferencePage()
                  .buildSettingEntries(context, ref)
                  .whereType<SettingCard<bool>>();
              card = cards.firstWhere(
                (item) => item.searchKeys.contains(SettingsSearchKey.quickBarOverlayAutoWidth),
              );
              return const SizedBox();
            },
          ),
        ),
      ),
    );

    final switchWidget = card.action!(card.value) as CSwitch;
    await tester.runAsync(() async {
      final applied = await switchWidget.onChanged!(true);
      expect(applied, isTrue);
    });
    final updated = container.read(preferenceSettingsProvider).requireValue;
    expect(updated.quickBarOverlayAutoWidth, isTrue);
  });
}
