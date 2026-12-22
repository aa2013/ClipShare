import 'package:clipshare/features/settings/utils/settings_text_styles.dart';
import 'package:clipshare/features/settings/widgets/card/setting_card.dart';
import 'package:clipshare/features/settings/widgets/card/setting_card_group.dart';
import 'package:clipshare_ui/clipshare_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('设置分组卡圆角与一级设置卡一致，四周留行悬浮间距', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: SettingCardGroup(
            showHeader: false,
            cardList: [
              SettingCard<int>(
                title: Text('Item'),
                value: 0,
              ),
            ],
          ),
        ),
      ),
    );

    final card = tester.widget<CCard>(find.byType(CCard));
    // 行自身 CListRow 已带内边距，分组卡再留 sp1 避免行悬浮态贴住圆角。
    expect(card.customPadding, EdgeInsets.all(CSpacings.standard.sp1));
    expect(card.borderRadius, BorderRadius.circular(CRadii.standard.lg));
  });

  testWidgets('无描述设置行与带单行描述设置行等高', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: CTheme.light(),
        home: const Scaffold(
          body: Column(
            children: [
              SettingCardGroup(
                showHeader: false,
                cardList: [
                  SettingCard<int>(
                    key: ValueKey('described'),
                    title: Text('Described'),
                    description: Text('Description'),
                    value: 0,
                  ),
                ],
              ),
              SettingCardGroup(
                showHeader: false,
                cardList: [
                  SettingCard<int>(
                    key: ValueKey('plain'),
                    title: Text('Plain'),
                    value: 0,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );

    final describedHeight = tester.getSize(find.byKey(const ValueKey('described'))).height;
    final plainHeight = tester.getSize(find.byKey(const ValueKey('plain'))).height;
    // 文本行高在布局时按整像素取整，允许亚像素误差。
    expect(plainHeight, closeTo(describedHeight, 0.5));
    // 行高以“标题+单行描述”的内容高度加上行自身上下内边距为准，不跟随一级分区卡整体高度。
    final expectedRowHeight = SettingsTextStyles.settingRowContentHeight + CSpacings.standard.sp2 * 2;
    expect(plainHeight, closeTo(expectedRowHeight, 0.5));
  });
}
