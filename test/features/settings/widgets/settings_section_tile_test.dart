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
      child: MaterialApp(
        home: Scaffold(
          body: SettingsSectionTile(
            section: .appearancePreference,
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

  testWidgets('无副标题一级设置卡与带单行副标题一级设置卡等高', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          theme: CTheme.light(),
          home: Scaffold(
            body: MediaQuery(
              data: const MediaQueryData(size: Size(400, 700)),
              child: Column(
                children: [
                  SettingsSectionTile(
                    key: const ValueKey('described'),
                    section: .appearancePreference,
                    onTap: () {},
                  ),
                  SettingsSectionTile(
                    key: const ValueKey('plain'),
                    section: .log,
                    onTap: () {},
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );

    final describedHeight = tester.getSize(find.byKey(const ValueKey('described'))).height;
    final plainHeight = tester.getSize(find.byKey(const ValueKey('plain'))).height;
    // 文本行高在布局时按整像素取整，允许亚像素误差。
    expect(plainHeight, closeTo(describedHeight, 0.5));
  });
}
