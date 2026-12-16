import 'package:clipshare/features/history/widgets/history_multi_selection_fab.dart';
import 'package:clipshare/l10n/gen/app_localizations_en.dart';
import 'package:clipshare/l10n/l10n_global.dart';
import 'package:clipshare_ui/clipshare_ui.dart';
import 'package:flutter_expandable_fab/flutter_expandable_fab.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  setUp(() {
    l10n = AppLocalizationsEn();
  });

  /// 固定视口尺寸与底部安全区后挂载多选 FAB，返回可定位按钮的测试环境。
  Future<void> pumpFabScene(
    WidgetTester tester, {
    required double bottomOffset,
  }) async {
    const bottomInset = 34.0;
    tester.view.devicePixelRatio = 1.0;
    tester.view.physicalSize = const Size(400, 800);
    tester.view.padding = const FakeViewPadding(bottom: bottomInset);
    tester.view.viewPadding = const FakeViewPadding(bottom: bottomInset);
    addTearDown(tester.view.reset);

    final controller = ScrollController();
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      MaterialApp(
        theme: CTheme.light(material: const CMaterialConfig(useBlur: false)),
        home: Scaffold(
          backgroundColor: Colors.transparent,
          floatingActionButtonLocation: ExpandableFab.location,
          floatingActionButton: HistoryMultiSelectionFab(
            selectMode: true,
            distance: 145,
            bottomOffset: bottomOffset,
            scrollController: controller,
            actions: [
              HistoryMultiSelectionFabAction(
                onPressed: () {},
                tooltip: 'action',
                child: const Icon(Icons.delete),
              ),
            ],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  /// 取图标所在 FAB 的整体矩形，用于核对按钮位置。
  Rect fabRectOf(WidgetTester tester, IconData icon) {
    final finder = find.ancestor(
      of: find.byIcon(icon),
      matching: find.byType(FloatingActionButton),
    );
    return tester.getRect(finder);
  }

  testWidgets('带底部安全区时回到顶部与多选按钮对齐且不与菜单重叠', (tester) async {
    const bottomInset = 34.0;
    const bottomOffset = 88 + bottomInset;
    const fabMargin = 16.0;
    const stackedGap = 13.0;
    await pumpFabScene(tester, bottomOffset: bottomOffset);

    final backTopRect = fabRectOf(tester, Icons.arrow_upward);
    final menuRect = fabRectOf(tester, Icons.menu);

    // 两个按钮右边缘贴齐，菜单按钮只受基础间距与调用方让位影响，不重复叠加安全区。
    expect(backTopRect.right, moreOrLessEquals(menuRect.right));
    expect(menuRect.bottom, moreOrLessEquals(800 - (fabMargin + bottomOffset)));
    // 菜单按钮在回到顶部按钮下方保持固定间距，不重叠。
    expect(menuRect.top - backTopRect.bottom, moreOrLessEquals(stackedGap));
  });

  testWidgets('弹窗无额外让位时按钮同样贴齐安全区且不重叠', (tester) async {
    const bottomInset = 34.0;
    const fabMargin = 16.0;
    const stackedGap = 13.0;
    await pumpFabScene(tester, bottomOffset: 0);

    final backTopRect = fabRectOf(tester, Icons.arrow_upward);
    final menuRect = fabRectOf(tester, Icons.menu);

    expect(backTopRect.right, moreOrLessEquals(menuRect.right));
    // 菜单按钮贴安全区底边，回到顶部按钮叠在其上方固定间距处。
    expect(menuRect.bottom, moreOrLessEquals(800 - (fabMargin + bottomInset)));
    expect(menuRect.top - backTopRect.bottom, moreOrLessEquals(stackedGap));
  });

  testWidgets('扇形按钮整体套气泡提示，未选中集动作降透明', (tester) async {
    final controller = ScrollController();
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      MaterialApp(
        theme: CTheme.light(material: const CMaterialConfig(useBlur: false)),
        home: Scaffold(
          floatingActionButtonLocation: ExpandableFab.location,
          floatingActionButton: HistoryMultiSelectionFab(
            selectMode: true,
            distance: 145,
            scrollController: controller,
            actions: [
              const HistoryMultiSelectionFabAction(
                onPressed: null,
                tooltip: 'disabled',
                child: Icon(Icons.delete),
              ),
              HistoryMultiSelectionFabAction(
                onPressed: () {},
                tooltip: 'enabled',
                child: const Icon(Icons.copy),
              ),
            ],
          ),
        ),
      ),
    );

    // 触发钮的提示覆盖整个按钮，而不是只覆盖图标
    final menuTooltip = find.ancestor(
      of: find.byIcon(Icons.menu),
      matching: find.byType(CTooltip),
    );
    final menuFab = find.ancestor(
      of: find.byIcon(Icons.menu),
      matching: find.byType(FloatingActionButton),
    );
    expect(menuTooltip, findsOneWidget);
    expect(tester.getSize(menuTooltip), tester.getSize(menuFab));

    final messages = tester
        .widgetList<CTooltip>(find.byType(CTooltip))
        .map((tooltip) => tooltip.message);
    expect(
      messages,
      containsAll(['Multi-select', 'Close', 'Back to top', 'disabled', 'enabled']),
    );

    // 未选中集的动作钮整钮降透明
    double opacityOf(String message) {
      final finder = find.descendant(
        of: find.byWidgetPredicate(
          (widget) => widget is CTooltip && widget.message == message,
        ),
        matching: find.byType(AnimatedOpacity),
      );
      return tester.widget<AnimatedOpacity>(finder).opacity;
    }

    expect(opacityOf('disabled'), 0.4);
    expect(opacityOf('enabled'), 1);
  });
}
