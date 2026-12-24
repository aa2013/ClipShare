import 'package:clipshare/features/history/widgets/filter/history_filter.dart';
import 'package:clipshare/l10n/l10n.dart';
import 'package:clipshare/shared/models/history/search_filter.dart';
import 'package:clipshare_ui/clipshare_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

Widget _wrap(HistoryFilter filter) {
  return MaterialApp(
    theme: CTheme.light(material: const CMaterialConfig(useBlur: false)),
    home: Scaffold(
      body: Center(
        child: SizedBox(width: 720, child: filter),
      ),
    ),
  );
}

/// 按文案查找气泡提示，不依赖提示面板是否已显示。
Finder _findTooltip(String message) {
  return find.byWidgetPredicate(
    (widget) => widget is CTooltip && widget.message == message,
  );
}

void main() {
  testWidgets('工具栏按钮、搜索框回调与筛选弹窗', (tester) async {
    var filter = SearchFilter();
    var applyCount = 0;
    var toggledSelection = 0;
    var toggledLayout = 0;
    var exported = 0;
    await tester.pumpWidget(
      _wrap(
        HistoryFilter(
          value: filter,
          devices: const [],
          tags: const [],
          sources: const [],
          onChanged: (value) {
            filter = value;
            applyCount++;
          },
          onContentChange: (text, {immediate = false}) {
            filter = filter.copyWith(content: text);
          },
          onExport: () => exported++,
          selectionEnabled: false,
          onToggleSelection: () => toggledSelection++,
          grid: false,
          onToggleLayout: () => toggledLayout++,
        ),
      ),
    );

    expect(find.text(l10n.historySearchPlaceholder), findsOneWidget);
    expect(_findTooltip(l10n.moreFilter), findsOneWidget);
    expect(_findTooltip(l10n.export2Excel), findsOneWidget);
    expect(_findTooltip(l10n.historySwitchToGrid), findsOneWidget);
    expect(_findTooltip(l10n.multiSelect), findsOneWidget);
    expect(
      tester.getCenter(find.text(l10n.historySearchPlaceholder)).dy,
      tester.getCenter(find.byIcon(Icons.search)).dy,
    );
    expect(
      tester.getCenter(find.byType(EditableText)).dy,
      tester.getCenter(find.byIcon(Icons.search)).dy,
    );

    await tester.tap(_findTooltip(l10n.export2Excel));
    await tester.tap(_findTooltip(l10n.historySwitchToGrid));
    await tester.tap(_findTooltip(l10n.multiSelect));
    expect(exported, 1);
    expect(toggledLayout, 1);
    expect(toggledSelection, 1);

    // 筛选按钮打开居中弹窗，表单五维条件与重置/确定按钮齐备。
    await tester.tap(_findTooltip(l10n.moreFilter));
    await tester.pumpAndSettle();
    expect(find.text(l10n.moreFilter), findsOneWidget);
    expect(find.text(l10n.dateRange), findsOneWidget);
    expect(find.text(l10n.syncStatus), findsOneWidget);
    expect(find.text(l10n.device), findsOneWidget);
    expect(find.text(l10n.tags), findsOneWidget);
    expect(find.text(l10n.source), findsOneWidget);
    expect(find.text(l10n.reset), findsOneWidget);
    expect(find.text(l10n.confirm), findsOneWidget);

    await tester.tap(find.text(l10n.confirm).last);
    await tester.pumpAndSettle();
    expect(find.text(l10n.dateRange), findsNothing);
    // 确认仅回写草稿一次，查询由条件更新统一触发。
    expect(applyCount, 1);

    await tester.enterText(find.byType(EditableText), 'abc');
    await tester.pump();
    expect(filter.content, 'abc');
    expect(find.byIcon(Icons.close), findsOneWidget);

    await tester.tap(find.byIcon(Icons.close));
    await tester.pump();
    expect(filter.content, '');
    expect(find.byIcon(Icons.close), findsNothing);
  });
}
