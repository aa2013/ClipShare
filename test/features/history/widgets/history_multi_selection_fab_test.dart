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
