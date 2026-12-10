import 'package:clipshare/shared/widgets/layouts/platform_title_button.dart';
import 'package:clipshare_ui/clipshare_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

/// 定位标题按钮内部的 InkWell，用于断言解析后的悬停参数。
InkWell _buttonInkWell(WidgetTester tester) {
  final finder = find.descendant(
    of: find.byType(PlatformTitleButton),
    matching: find.byType(InkWell),
  );
  return tester.widget<InkWell>(finder);
}

/// 以指定主题渲染一个标题栏按钮。
Future<void> _pumpButton(
  WidgetTester tester, {
  required ThemeData theme,
  required VoidCallback? onTap,
  Color? hoverColor,
}) {
  return tester.pumpWidget(MaterialApp(
    theme: theme,
    home: Scaffold(
      body: PlatformTitleButton(
        size: 35,
        icon: Icons.close,
        onTap: onTap,
        hoverColor: hoverColor,
      ),
    ),
  ));
}

void main() {
  testWidgets('浅色主题默认悬停底色取 stageHover', (tester) async {
    await _pumpButton(tester, theme: CTheme.light(), onTap: () {});
    expect(_buttonInkWell(tester).hoverColor, AppColors.light.stageHover);
  });

  testWidgets('深色主题默认悬停底色取深色 stageHover', (tester) async {
    await _pumpButton(tester, theme: CTheme.dark(), onTap: () {});
    expect(_buttonInkWell(tester).hoverColor, AppColors.dark.stageHover);
  });

  testWidgets('不可点击时不反馈悬停', (tester) async {
    await _pumpButton(tester, theme: CTheme.light(), onTap: null);
    expect(_buttonInkWell(tester).hoverColor, Colors.transparent);
  });

  testWidgets('显式悬停色优先于主题 token', (tester) async {
    await _pumpButton(
      tester,
      theme: CTheme.light(),
      onTap: () {},
      hoverColor: Colors.red,
    );
    expect(_buttonInkWell(tester).hoverColor, Colors.red);
  });
}
