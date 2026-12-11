import 'package:clipshare/core/settings/quick/quick_settings.dart';
import 'package:clipshare/core/settings/quick/quick_settings_provider.dart';
import 'package:clipshare/features/settings/enums/settings_section.dart';
import 'package:clipshare/features/settings/widgets/section/settings_section_tile.dart';
import 'package:clipshare/l10n/gen/app_localizations_en.dart';
import 'package:clipshare/l10n/l10n_global.dart';
import 'package:clipshare_ui/clipshare_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  setUp(() {
    l10n = AppLocalizationsEn();
  });

  testWidgets('一级设置卡使用玻璃底色，点击触发跳转回调', (tester) async {
    var taps = 0;
    await tester.pumpWidget(ProviderScope(
      overrides: [
        // 快捷设置依赖配置查询，用固定值替换，避免测试触达数据库。
        quickSettingsProvider.overrideWith((ref) => const QuickSettings()),
      ],
      child: MaterialApp(
        home: Scaffold(
          body: SettingsSectionTile(
            section: .preference,
            onTap: () => taps++,
          ),
        ),
      ),
    ));
    final card = tester.widget<CCard>(find.byType(CCard));
    expect(card.tone, CCardTone.glass);
    await tester.tap(find.byType(SettingsSectionTile));
    expect(taps, 1);
  });
}
