import 'package:clipshare/features/settings/widgets/nav/settings_nav_item.dart';
import 'package:clipshare_ui/clipshare_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('设置导航项点击回调，选中态使用品牌底色文字', (tester) async {
    var taps = 0;
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: SettingsNavItem(
          icon: Icons.tune,
          label: '通用',
          selected: true,
          onTap: () => taps++,
        ),
      ),
    ));
    final selectedText = tester.widget<Text>(find.text('通用'));
    expect(selectedText.style?.color, AppColors.light.brandSoftInk);
    await tester.tap(find.byType(SettingsNavItem));
    expect(taps, 1);
  });

  testWidgets('设置导航项未选中时使用次级文字色', (tester) async {
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: SettingsNavItem(
          icon: Icons.tune,
          label: '通用',
          selected: false,
          onTap: () {},
        ),
      ),
    ));
    final text = tester.widget<Text>(find.text('通用'));
    expect(text.style?.color, AppColors.light.ink2);
  });
}