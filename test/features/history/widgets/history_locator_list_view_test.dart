import 'dart:async';

import 'package:clipshare/core/database/tables/history.dart';
import 'package:clipshare/core/services/clipboard/clipboard_source_provider.dart';
import 'package:clipshare/core/services/device/device_provider.dart';
import 'package:clipshare/core/services/script/script_provider.dart';
import 'package:clipshare/core/services/tag/tag_provider.dart';
import 'package:clipshare/features/history/models/history_locator_state.dart';
import 'package:clipshare/features/history/utils/history_card_anchor_registry.dart';
import 'package:clipshare/features/history/widgets/card/history_card.dart';
import 'package:clipshare/features/history/widgets/history_multi_selection_controller.dart';
import 'package:clipshare/features/history/widgets/history_multi_selection_fab.dart';
import 'package:clipshare/features/history/widgets/locator/history_locator_list_view.dart';
import 'package:clipshare/l10n/gen/app_localizations_en.dart';
import 'package:clipshare/l10n/l10n_global.dart';
import 'package:clipshare_ui/clipshare_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_staggered_grid_view/src/widgets/masonry_grid_view.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../helpers/history_notifier_fakes.dart';

const _viewport = Size(384, 700);

/// 定位列表展示的 30 条记录，按 id 降序。
List<History> _records() {
  return [
    for (var id = 30; id >= 1; id--)
      testHistory(id: id, content: 'record $id'),
  ];
}

/// 目标卡片期望停留的内容区矩形。
const _alignRect = Rect.fromLTWH(16, 120, 352, 100);

/// 挂载定位态列表并等待首帧布局与目标原位校正完成。
Future<HistoryMultiSelectionController> _pumpLocatorList(
  WidgetTester tester, {
  required Future<void> Function() onLoadNewer,
  required Future<void> Function() onLoadOlder,
  Future Function(FutureOr<List<History>> Function(int lastId))? onExport,
  int targetId = 15,
  Rect alignRect = _alignRect,
}) async {
  setViewSize(tester, _viewport);
  final selection = HistoryMultiSelectionController();
  addTearDown(selection.dispose);
  final container = ProviderContainer(
    overrides: [
      deviceProvider.overrideWith(FakeDeviceNotifier.new),
      tagProvider.overrideWith(FakeTagNotifier.new),
      clipboardSourceProvider.overrideWith(FakeClipboardSourceNotifier.new),
    ],
  );
  addTearDown(container.dispose);
  await container.read(deviceProvider.future);
  await container.read(tagProvider.future);
  await container.read(clipboardSourceProvider.future);
  final records = _records();
  final boundaryKey = GlobalKey();
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: MaterialApp(
        theme: CTheme.light(material: const CMaterialConfig(useBlur: false)),
        home: Scaffold(
          body: SizedBox.expand(
            key: boundaryKey,
            child: HistoryLocatorListView(
              state: HistoryLocatorState(
                active: true,
                presented: true,
                targetId: targetId,
                list: records,
                hasNewer: true,
                hasOlder: true,
              ),
              selectionController: selection,
              anchorRegistry: HistoryCardAnchorRegistry(),
              alignTargetRect: alignRect,
              contentBoundaryKey: boundaryKey,
              grid: false,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              showReturnAction: true,
              onReturnActionRequested: (_) {},
              onReturnToSearchRequested: () {},
              onLoadNewer: onLoadNewer,
              onLoadOlder: onLoadOlder,
              onRefresh: () async {},
              onExport: onExport,
            ),
          ),
        ),
      ),
    ),
  );
  // 目标位于视口外时需要跨帧滚动并等待实测对齐完成。
  for (var i = 0; i < 8; i++) {
    await tester.pump();
  }
  return selection;
}

/// 取定位列表的垂直滚动位置。
ScrollPosition _verticalPosition(WidgetTester tester) {
  final scrollable = find
      .descendant(
        of: find.byType(MasonryGridView),
        matching: find.byWidgetPredicate(
          (widget) =>
              widget is Scrollable && widget.axisDirection == AxisDirection.down,
        ),
      )
      .first;
  return tester.state<ScrollableState>(scrollable).position;
}

void main() {
  setUp(() {
    l10n = AppLocalizationsEn();
  });

  testWidgets('打开时目标卡片保持原内容区位置，并展示返回按钮与定位态菜单模式', (tester) async {
    await _pumpLocatorList(
      tester,
      onLoadNewer: () async {},
      onLoadOlder: () async {},
    );

    final targetFinder = find.byWidgetPredicate(
      (widget) => widget is HistoryCard && widget.history.id == 15,
    );
    expect(targetFinder, findsOneWidget);
    final targetRect = tester.getRect(targetFinder);
    expect(targetRect.top, closeTo(_alignRect.top, 1.0));
    expect(targetRect.bottom, lessThanOrEqualTo(_viewport.height));

    final target = tester.widget<HistoryCard>(targetFinder);
    expect(target.onReturnPressed, isNotNull);
    expect(target.onLocatePressed, isNull);
    expect(target.menuOptions.showReturnToSearch, isTrue);
    expect(target.menuOptions.showLocate, isFalse);

    final other = tester.widgetList<HistoryCard>(find.byType(HistoryCard)).where(
          (card) => card.history.id != 15,
        );
    expect(other, isNotEmpty);
    for (final card in other) {
      expect(card.onLocatePressed, isNull);
      expect(card.onReturnPressed, isNull);
      expect(card.menuOptions.showReturnToSearch, isTrue);
      expect(card.menuOptions.showLocate, isFalse);
    }
  });

  testWidgets('上方更新记录不足时目标回退到列表顶部', (tester) async {
    await _pumpLocatorList(
      tester,
      onLoadNewer: () async {},
      onLoadOlder: () async {},
      targetId: 30,
      alignRect: const Rect.fromLTWH(16, 300, 352, 100),
    );

    final targetFinder = find.byWidgetPredicate(
      (widget) => widget is HistoryCard && widget.history.id == 30,
    );
    final targetRect = tester.getRect(targetFinder);
    expect(targetRect.top, lessThan(300));
    expect(targetRect.top, closeTo(8, 1.0));
  });

  testWidgets('滚动到顶部加载更新记录，滚动到底部加载更早记录', (tester) async {
    var newerCount = 0;
    var olderCount = 0;
    await _pumpLocatorList(
      tester,
      onLoadNewer: () async {
        newerCount++;
      },
      onLoadOlder: () async {
        olderCount++;
      },
    );

    final position = _verticalPosition(tester);
    await tester.pump();
    expect(olderCount, 0);
    expect(newerCount, 0);

    position.jumpTo(position.maxScrollExtent);
    await tester.pump();
    await tester.pump();
    expect(olderCount, 1);

    position.jumpTo(0);
    await tester.pump();
    await tester.pump();
    expect(newerCount, 1);
  });

  testWidgets('定位态支持多选、合并复制与导出动作', (tester) async {
    final selection = await _pumpLocatorList(
      tester,
      onLoadNewer: () async {},
      onLoadOlder: () async {},
      onExport: (loadData) async {},
    );
    selection.enable();
    final records = _records();
    selection.toggleItem(records.firstWhere((item) => item.id == 15));
    selection.toggleItem(records.firstWhere((item) => item.id == 14));
    await tester.pump();

    expect(selection.selectedCount, 2);
    expect(selection.canMergeCopy, isTrue);
    final fab = tester.widget<HistoryMultiSelectionFab>(
      find.byType(HistoryMultiSelectionFab),
    );
    expect(fab.selectMode, isTrue);
    final enabledActions = fab.actions.where((action) => action.onPressed != null);
    expect(enabledActions.length, 4);
    final targetCard = tester.widget<HistoryCard>(
      find.byWidgetPredicate(
        (widget) => widget is HistoryCard && widget.history.id == 15,
      ),
    );
    expect(targetCard.selectMode, isTrue);
    expect(targetCard.selected, isTrue);
  });

  testWidgets('定位态右键菜单返回搜索结果，不展示定位项', (tester) async {
    var returned = 0;
    final selection = HistoryMultiSelectionController();
    addTearDown(selection.dispose);
    final container = ProviderContainer(
      overrides: [
        deviceProvider.overrideWith(FakeDeviceNotifier.new),
        tagProvider.overrideWith(FakeTagNotifier.new),
        clipboardSourceProvider.overrideWith(FakeClipboardSourceNotifier.new),
        scriptsProvider.overrideWith(FakeScriptsNotifier.new),
      ],
    );
    addTearDown(container.dispose);
    await container.read(deviceProvider.future);
    await container.read(tagProvider.future);
    await container.read(clipboardSourceProvider.future);
    setViewSize(tester, _viewport);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          theme: CTheme.light(material: const CMaterialConfig(useBlur: false)),
          home: Scaffold(
            body: HistoryLocatorListView(
              state: HistoryLocatorState(
                active: true,
                presented: true,
                targetId: 15,
                list: _records(),
                hasNewer: true,
                hasOlder: true,
              ),
              selectionController: selection,
              anchorRegistry: HistoryCardAnchorRegistry(),
              grid: false,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              showReturnAction: true,
              onReturnActionRequested: (_) {},
              onReturnToSearchRequested: () => returned++,
              onLoadNewer: () async {},
              onLoadOlder: () async {},
              onRefresh: () async {},
            ),
          ),
        ),
      ),
    );
    for (var i = 0; i < 8; i++) {
      await tester.pump();
    }

    final targetFinder = find.byWidgetPredicate(
      (widget) => widget is HistoryCard && widget.history.id == 15,
    );
    final detector = tester.widget<GestureDetector>(
      find.descendant(
        of: targetFinder,
        matching: find.byWidgetPredicate(
          (widget) => widget is GestureDetector && widget.onSecondaryTapDown != null,
        ),
      ),
    );
    detector.onSecondaryTapDown!(TapDownDetails(globalPosition: const Offset(150, 200)));
    await tester.pump(const Duration(milliseconds: 250));
    await tester.pumpAndSettle();

    final panel = tester.widget<CContextMenuPanel>(
      find.byType(CContextMenuPanel),
    );
    final labels = panel.entries.map((entry) => entry.label).toList();
    expect(labels.first, l10n.historyReturnToSearch);
    expect(labels, isNot(contains(l10n.historyLocateAction)));

    await tester.tap(find.text(l10n.historyReturnToSearch));
    await tester.pumpAndSettle();
    expect(returned, 1);
  });
}
