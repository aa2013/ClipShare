import 'package:clipshare/core/constants/platform_constants.dart';
import 'package:clipshare/core/database/app_database.dart';
import 'package:clipshare/core/database/app_database_provider.dart';
import 'package:clipshare/core/settings/preference/preference_settings_provider.dart';
import 'package:clipshare/features/settings/enums/settings_search_key.dart';
import 'package:clipshare/features/settings/pages/level2/settings_preference_page.dart';
import 'package:clipshare/features/settings/widgets/card/setting_card.dart';
import 'package:clipshare/l10n/gen/app_localizations_en.dart';
import 'package:clipshare/l10n/l10n_global.dart';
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
      ],
    );
    await container.read(appDbProvider.future);
  });

  tearDown(() async {
    container.dispose();
    await database.close();
  });

  testWidgets('偏好页：快捷栏浮层宽度自适应默认关闭且仅移动端展示', (tester) async {
    await tester.runAsync(() => container.read(preferenceSettingsProvider.future));
    late SettingCard<bool> card;
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          home: Consumer(
            builder: (context, ref, child) {
              // 直接检查完整条目集合，包含被当前平台隐藏的设置。
              final cards = const SettingsPreferencePage()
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

  testWidgets('偏好页：开启快捷栏浮层宽度自适应后写库并刷新配置', (tester) async {
    await tester.runAsync(() => container.read(preferenceSettingsProvider.future));
    late SettingCard<bool> card;
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          home: Consumer(
            builder: (context, ref, child) {
              final cards = const SettingsPreferencePage()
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
