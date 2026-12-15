import 'package:clipshare/core/database/app_database.dart';
import 'package:clipshare/core/database/app_database_provider.dart';
import 'package:clipshare/core/services/clipboard/clipboard_source_provider.dart';
import 'package:clipshare/core/services/device/device_provider.dart';
import 'package:clipshare/core/services/history/history_event.dart';
import 'package:clipshare/core/services/tag/tag_provider.dart';
import 'package:clipshare/core/settings/quick_bar/quick_bar_config.dart';
import 'package:clipshare/core/settings/quick_bar/quick_bar_config_provider.dart';
import 'package:clipshare/features/history/models/history_locator_state.dart';
import 'package:clipshare/features/history/pages/history_page.dart';
import 'package:clipshare/features/history/providers/history_locator_provider.dart';
import 'package:clipshare/features/history/providers/history_provider.dart';
import 'package:clipshare/features/history/providers/search_provider.dart';
import 'package:clipshare/features/history/utils/history_card_layout.dart';
import 'package:clipshare/features/history/widgets/card/history_card.dart';
import 'package:clipshare/features/history/widgets/card/history_card_skeleton.dart';
import 'package:clipshare/features/history/widgets/history_detail_sheet.dart';
import 'package:clipshare/features/history/widgets/history_list_view.dart';
import 'package:clipshare/features/history/widgets/locator/history_locator_header.dart';
import 'package:clipshare/features/history/widgets/locator/history_locator_list_view.dart';
import 'package:clipshare/features/history/widgets/locator/history_locator_stage.dart';
import 'package:clipshare/features/history/widgets/locator/history_reveal_clip.dart';
import 'package:clipshare/features/history/widgets/locator/history_reveal_overlay.dart';
import 'package:clipshare/l10n/gen/app_localizations_en.dart';
import 'package:clipshare/l10n/l10n_global.dart';
import 'package:clipshare/shared/models/history/op_method.dart';
import 'package:clipshare/shared/models/history/search_filter.dart';
import 'package:clipshare/shared/utils/toast.dart';
import 'package:clipshare/shared/widgets/app_bar_back_button.dart';
import 'package:clipshare_ui/clipshare_ui.dart';
import 'package:drift/drift.dart' show DatabaseConnection;
import 'package:drift/native.dart';
import 'package:flutter/foundation.dart' show debugDefaultTargetPlatformOverride;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_staggered_grid_view/src/widgets/masonry_grid_view.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nativeapi_flutter/nativeapi_flutter.dart' show WindowId;

import '../../../helpers/history_notifier_fakes.dart';

/// 固定展示搜索结果的搜索状态源。
class _LocateSearchNotifier extends SearchNotifier {
  _LocateSearchNotifier(this.results);

  final List<History> results;

  @override
  SearchState build(WindowId? windowId) {
    return SearchState(
      filter: SearchFilter(content: 'match'),
      searching: true,
      list: results,
    );
  }

  @override
  void updateFilter(SearchFilter filter) {}

  @override
  void reset() {
    state = SearchState(filter: SearchFilter());
  }
}

/// 可手动控制首批数据完成时机的定位状态源，用于验证骨架等待与浪花轮次。
class _ManualLocatorNotifier extends HistoryLocatorNotifier {
  @override
  Future<bool> activate(
    History target, {
    required int newerCount,
    required int olderCount,
  }) async {
    state = HistoryLocatorState(
      active: true,
      loading: true,
      targetId: target.id,
      list: [target],
      hasNewer: true,
      hasOlder: true,
    );
    return true;
  }

  /// 结束首批加载并写入完整窗口。
  void finishLoad(List<History> list) {
    state = state.copyWith(
      list: list,
      loading: false,
      hasNewer: false,
      hasOlder: false,
    );
  }
}

/// 记录首批加载入参并走真实加载逻辑的定位状态源。
class _RecordingLocatorNotifier extends HistoryLocatorNotifier {
  int? lastNewerCount;
  int? lastOlderCount;

  @override
  Future<bool> activate(
    History target, {
    required int newerCount,
    required int olderCount,
  }) {
    lastNewerCount = newerCount;
    lastOlderCount = olderCount;
    return super.activate(
      target,
      newerCount: newerCount,
      olderCount: olderCount,
    );
  }
}

/// 写入 1..30 的连续记录。
Future<void> _insertHistories(AppDatabase db) async {
  for (var id = 1; id <= 30; id++) {
    await db.historyDao.add(
      testHistory(id: id, content: 'record $id'),
    );
  }
}

/// 创建挂载历史页所需的容器并预取筛选数据源。
Future<ProviderContainer> _createContainer(
  AppDatabase db, {
  required List<History> searchResults,
  HistoryLocatorNotifier Function()? locatorOverride,
}) async {
  final container = ProviderContainer(
    overrides: [
      appDbProvider.overrideWith((ref) async => db),
      deviceProvider.overrideWith(FakeDeviceNotifier.new),
      tagProvider.overrideWith(FakeTagNotifier.new),
      clipboardSourceProvider.overrideWith(FakeClipboardSourceNotifier.new),
      historiesProvider.overrideWith(() => FakeHistoriesNotifier(const [])),
      searchProvider(null).overrideWith(
        () => _LocateSearchNotifier(searchResults),
      ),
      quickBarConfigProvider.overrideWith((ref) async => QuickBarConfig.defaults),
      if (locatorOverride != null)
        historyLocatorProvider(null).overrideWith(locatorOverride),
    ],
  );
  await container.read(deviceProvider.future);
  await container.read(tagProvider.future);
  await container.read(clipboardSourceProvider.future);
  return container;
}

/// 挂载历史页并推进首帧。
Future<void> _pumpHistoryPage(
  WidgetTester tester,
  ProviderContainer container, {
  CToastController? toastController,
}) async {
  final app = MaterialApp(
    theme: CTheme.light(material: const CMaterialConfig(useBlur: false)),
    home: const Scaffold(body: HistoryPage()),
  );
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: toastController == null
          ? app
          : ToastScope(controller: toastController, child: app),
    ),
  );
  await tester.pump();
}

/// 在等待原生异步（截图/数据库）的同时小步推进一帧。
Future<void> _settleAsync(WidgetTester tester) async {
  await tester.runAsync(() async {
    await Future<void>.delayed(const Duration(milliseconds: 5));
  });
  await tester.pump();
}

/// 按条件等待界面状态出现。
Future<void> _pumpUntil(
  WidgetTester tester,
  bool Function() condition, {
  int tries = 120,
}) async {
  for (var i = 0; i < tries; i++) {
    if (condition()) {
      return;
    }
    await _settleAsync(tester);
  }
  fail('界面状态未在预期步数内达成');
}

/// 等待异步快照、数据库查询与动画推进到定位态。
Future<void> _waitForLocated(
  WidgetTester tester,
  ProviderContainer container,
) async {
  for (var i = 0; i < 60; i++) {
    await tester.runAsync(() async {
      await Future<void>.delayed(const Duration(milliseconds: 10));
    });
    await tester.pump(const Duration(milliseconds: 120));
    final state = container.read(historyLocatorProvider(null));
    final locked = find.byWidgetPredicate(
      (widget) => widget is AbsorbPointer && widget.absorbing,
    );
    if (state.presented &&
        state.initialLoadCompleted &&
        find.byType(HistoryLocatorListView).evaluate().isNotEmpty &&
        find.byType(HistoryLocatorStage).evaluate().isEmpty &&
        find.byType(HistoryRevealOverlay).evaluate().isEmpty &&
        locked.evaluate().isEmpty) {
      return;
    }
  }
  fail('定位过渡未在预期步数内完成');
}

/// 按记录 id 查找当前上台的卡片。
Finder _cardOf(int id) {
  return find.byWidgetPredicate(
    (widget) => widget is HistoryCard && widget.history.id == id,
  );
}

/// 取卡片上的定位按钮。
Finder _locateButtonOf(int id) {
  return find.descendant(
    of: _cardOf(id),
    matching: find.byWidgetPredicate(
      (widget) => widget is CIconButton && widget.icon is Icon &&
          (widget.icon as Icon).icon == Icons.my_location_rounded,
    ),
  );
}

/// 取卡片上的返回搜索结果按钮。
Finder _returnButtonOf(int id) {
  return find.descendant(
    of: _cardOf(id),
    matching: find.byWidgetPredicate(
      (widget) => widget is CIconButton && widget.icon is Icon &&
          (widget.icon as Icon).icon == Icons.arrow_back_rounded,
    ),
  );
}

/// 触发卡片定位按钮。
void _pressLocate(WidgetTester tester, int id) {
  final button = tester.widget<CIconButton>(_locateButtonOf(id));
  button.onPressed!();
}

/// 取某条记录当前上台卡片的全局矩形。
Rect _cardRect(WidgetTester tester, int id) => tester.getRect(_cardOf(id));

/// 搜索列表的垂直滚动位置。
double _searchScrollOffset(WidgetTester tester) {
  final scrollable = find.descendant(
    of: find.byType(MasonryGridView),
    matching: find.byWidgetPredicate(
      (widget) => widget is Scrollable && widget.axisDirection == AxisDirection.down,
    ),
  );
  return tester.state<ScrollableState>(scrollable.first).position.pixels;
}

void main() {
  late AppDatabase db;

  setUp(() async {
    l10n = AppLocalizationsEn();
    db = AppDatabase(DatabaseConnection(NativeDatabase.memory()));
    await _insertHistories(db);
  });

  tearDown(() async {
    await db.close();
  });

  testWidgets('搜索结果卡片可点击定位并进入定位态', (tester) async {
    setViewSize(tester, const Size(384, 700));
    final target = (await db.historyDao.getById(15))!;
    final container = await _createContainer(db, searchResults: [target]);
    addTearDown(container.dispose);
    await _pumpHistoryPage(tester, container);

    _pressLocate(tester, 15);
    await tester.pump();
    await _waitForLocated(tester, container);

    expect(find.byType(HistoryLocatorListView), findsOneWidget);
    final state = container.read(historyLocatorProvider(null));
    expect(state.presented, isTrue);
    expect(state.list.length, 30);
    expect(state.list.first.id, 30);
    expect(state.list.last.id, 1);

    final cards = tester.widgetList<HistoryCard>(find.byType(HistoryCard));
    expect(cards, isNotEmpty);
    expect(
      cards.where((card) => card.history.id == 15).single.highlighted,
      isTrue,
    );
    expect(_cardRect(tester, 15).top, inInclusiveRange(0, 700));
    expect(_cardRect(tester, 15).bottom, inInclusiveRange(0, 700));
    expect(_returnButtonOf(15), findsOneWidget);
    expect(find.byIcon(Icons.my_location_rounded), findsNothing);
  });

  testWidgets('揭示期间锁定交互并固定目标卡片位置，动画结束后自然落位', (tester) async {
    setViewSize(tester, const Size(384, 700));
    final target = (await db.historyDao.getById(15))!;
    final container = await _createContainer(db, searchResults: [target]);
    addTearDown(container.dispose);
    await _pumpHistoryPage(tester, container);

    final searchRect = _cardRect(tester, 15);
    _pressLocate(tester, 15);
    await tester.pump();

    await _pumpUntil(
      tester,
      () => find.byType(HistoryRevealOverlay).evaluate().isNotEmpty,
    );

    expect(find.byType(HistoryLocatorStage), findsOneWidget);
    // 揭示期间定位层被裁剪在圆内，圆外仅保留旧视图快照。
    final locateClip = tester.widget<HistoryRevealProgressClip>(
      find.ancestor(
        of: find.byType(HistoryLocatorStage),
        matching: find.byType(HistoryRevealProgressClip),
      ).first,
    );
    expect(locateClip.enabled, isTrue);
    expect(locateClip.inside, isTrue);
    final overlay = tester.widget<HistoryRevealOverlay>(
      find.byType(HistoryRevealOverlay),
    );
    expect(overlay.reverse, isFalse);
    expect(overlay.snapshot, isNotNull);
    expect(overlay.progress, lessThan(1));
    expect(
      find.ancestor(
        of: find.byType(HistoryRevealOverlay),
        matching: find.byWidgetPredicate(
          (widget) => widget is AbsorbPointer && widget.absorbing,
        ),
      ),
      findsOneWidget,
    );
    final searchList = tester.widget<ClipListView>(
      find.byType(ClipListView, skipOffstage: false),
    );
    expect(searchList.interactionLocked, isTrue);
    // 舞台目标卡片固定在原来搜索卡片的位置。
    final stageRect = _cardRect(tester, 15);
    expect(stageRect.left, closeTo(searchRect.left, 0.01));
    expect(stageRect.top, closeTo(searchRect.top, 0.01));
    expect(stageRect.width, closeTo(searchRect.width, 0.01));
    expect(stageRect.height, closeTo(searchRect.height, 0.01));

    // 锁定期间系统返回不退出定位流程。
    await tester.binding.handlePopRoute();
    await tester.pump();
    expect(find.byType(HistoryLocatorStage), findsOneWidget);

    await _waitForLocated(tester, container);
    expect(find.byType(HistoryRevealOverlay), findsNothing);
    expect(
      find.byWidgetPredicate(
        (widget) => widget is AbsorbPointer && widget.absorbing,
      ),
      findsNothing,
    );
    expect(_returnButtonOf(15), findsOneWidget);
    // 结算后目标卡片仍停留在定位前的原位置，而非自动滚动到视口中央。
    final settledRect = _cardRect(tester, 15);
    expect(settledRect.top, closeTo(searchRect.top, 1.0));
    expect(settledRect.left, closeTo(searchRect.left, 1.0));
  });

  testWidgets('目标记录不存在时停留搜索页并提示', (tester) async {
    setViewSize(tester, const Size(384, 700));
    final target = (await db.historyDao.getById(15))!;
    final container = await _createContainer(db, searchResults: [target]);
    addTearDown(container.dispose);
    final toastController = CToastController();
    addTearDown(toastController.dispose);
    await _pumpHistoryPage(tester, container, toastController: toastController);
    await db.historyDao.deleteHistory(15);

    _pressLocate(tester, 15);
    await tester.pump();
    for (var i = 0; i < 20; i++) {
      await _settleAsync(tester);
      if (toastController.items.isNotEmpty) {
        break;
      }
    }

    final state = container.read(historyLocatorProvider(null));
    expect(state.active, isFalse);
    expect(state.presented, isFalse);
    expect(find.byType(HistoryRevealOverlay), findsNothing);
    expect(find.byType(HistoryLocatorListView), findsNothing);
    expect(_cardOf(15), findsOneWidget);
    expect(
      toastController.items.map((item) => item.message),
      contains(l10n.historyRecordNotFound),
    );
    expect(
      find.byWidgetPredicate(
        (widget) => widget is AbsorbPointer && widget.absorbing,
      ),
      findsNothing,
    );
  });

  testWidgets('首批数据未就绪时移除快照并完整重复浪花轮次，就绪后结算', (tester) async {
    setViewSize(tester, const Size(384, 700));
    final target = (await db.historyDao.getById(15))!;
    final notifier = _ManualLocatorNotifier();
    final container = await _createContainer(
      db,
      searchResults: [target],
      locatorOverride: () => notifier,
    );
    addTearDown(container.dispose);
    await _pumpHistoryPage(tester, container);

    _pressLocate(tester, 15);
    await tester.pump();
    await _pumpUntil(
      tester,
      () => find.byType(HistoryRevealOverlay).evaluate().isNotEmpty,
    );
    final firstOverlay = tester.widget<HistoryRevealOverlay>(
      find.byType(HistoryRevealOverlay),
    );
    expect(firstOverlay.snapshot, isNotNull);
    expect(find.byType(HistoryLocatorStage), findsOneWidget);
    final skeletonFinder = find.byType(HistoryCardSkeleton);
    expect(skeletonFinder, findsWidgets);
    final skeletonRect = tester.getRect(skeletonFinder.first);
    final targetRect = tester.getRect(
      find.byWidgetPredicate(
        (widget) => widget is HistoryCard && widget.history.id == 15,
      ),
    );
    expect(skeletonRect.width, closeTo(targetRect.width, 0.01));
    expect(skeletonRect.height, closeTo(targetRect.height, 0.01));

    // 第一轮动画完整结束后数据仍未就绪：移除旧快照，保留骨架并继续下一次完整轮次。
    for (var i = 0; i < 20; i++) {
      await tester.pump(const Duration(milliseconds: 50));
      final current = tester.widget<HistoryRevealOverlay>(
        find.byType(HistoryRevealOverlay),
      );
      if (current.snapshot == null) {
        break;
      }
    }
    final waitingOverlay = tester.widget<HistoryRevealOverlay>(
      find.byType(HistoryRevealOverlay),
    );
    expect(waitingOverlay.snapshot, isNull);
    expect(find.byType(HistoryLocatorStage), findsOneWidget);
    expect(find.byType(HistoryCardSkeleton), findsWidgets);
    expect(find.byType(HistoryLocatorListView), findsNothing);

    // 第二轮进行中数据就绪，仍需等待本轮完整结束才进入结算。
    for (var i = 0; i < 20; i++) {
      final current = tester.widget<HistoryRevealOverlay>(
        find.byType(HistoryRevealOverlay),
      );
      if (current.progress > 0.1 && current.progress < 0.5) {
        break;
      }
      await tester.pump(const Duration(milliseconds: 50));
    }
    notifier.finishLoad([target]);
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.byType(HistoryRevealOverlay), findsOneWidget);
    expect(find.byType(HistoryLocatorStage), findsOneWidget);
    final midProgress = tester
        .widget<HistoryRevealOverlay>(find.byType(HistoryRevealOverlay))
        .progress;
    await tester.pump(const Duration(milliseconds: 100));
    final laterProgress = tester
        .widget<HistoryRevealOverlay>(find.byType(HistoryRevealOverlay))
        .progress;
    expect(laterProgress, greaterThan(midProgress));
    expect(find.byType(HistoryLocatorStage), findsOneWidget);

    for (var i = 0; i < 30; i++) {
      if (find.byType(HistoryRevealOverlay).evaluate().isEmpty) {
        break;
      }
      await tester.pump(const Duration(milliseconds: 50));
    }
    expect(find.byType(HistoryRevealOverlay), findsNothing);
    for (var i = 0; i < 20; i++) {
      if (find.byType(HistoryLocatorListView).evaluate().isNotEmpty &&
          find.byType(HistoryLocatorStage).evaluate().isEmpty &&
          find.byType(HistoryRevealOverlay).evaluate().isEmpty) {
        break;
      }
      await tester.pump(const Duration(milliseconds: 50));
    }
    await tester.pump();
    expect(find.byType(HistoryLocatorStage), findsNothing);
    expect(find.byType(HistoryLocatorListView), findsOneWidget);
    expect(container.read(historyLocatorProvider(null)).loading, isFalse);
  });

  testWidgets('卡片返回图标触发反向镜像并保持搜索滚动位置', (tester) async {
    setViewSize(tester, const Size(384, 700));
    final results = <History>[
      for (var id = 30; id >= 1; id--)
        testHistory(id: id, content: 'record $id'),
    ];
    final container = await _createContainer(db, searchResults: results);
    addTearDown(container.dispose);
    await _pumpHistoryPage(tester, container);

    await tester.drag(find.byType(MasonryGridView), const Offset(0, -80));
    await tester.pumpAndSettle();
    final searchOffset = _searchScrollOffset(tester);
    expect(searchOffset, greaterThan(0));

    _pressLocate(tester, 28);
    await tester.pump();
    await _waitForLocated(tester, container);
    expect(find.byType(HistoryLocatorListView), findsOneWidget);

    final returnButton = _returnButtonOf(28);
    expect(returnButton, findsOneWidget);
    tester.widget<CIconButton>(returnButton).onPressed!();
    await tester.pump();
    await _pumpUntil(
      tester,
      () => find.byType(HistoryRevealOverlay).evaluate().isNotEmpty,
    );

    final overlay = tester.widget<HistoryRevealOverlay>(
      find.byType(HistoryRevealOverlay),
    );
    expect(overlay.reverse, isTrue);
    expect(overlay.snapshotInsideCircle, isTrue);
    expect(overlay.snapshot, isNotNull);
    // 反向揭示期间搜索层被裁剪在圆外，圆内仅保留旧定位快照。
    final searchClip = tester.widget<HistoryRevealProgressClip>(
      find.ancestor(
        of: find.byType(MasonryGridView),
        matching: find.byType(HistoryRevealProgressClip),
      ).first,
    );
    expect(searchClip.enabled, isTrue);
    expect(searchClip.inside, isFalse);
    expect(
      find.ancestor(
        of: find.byType(HistoryRevealOverlay),
        matching: find.byWidgetPredicate(
          (widget) => widget is AbsorbPointer && widget.absorbing,
        ),
      ),
      findsOneWidget,
    );
    expect(find.byType(HistoryLocatorListView), findsNothing);
    expect(find.byType(MasonryGridView), findsOneWidget);

    for (var i = 0; i < 40; i++) {
      if (find.byType(HistoryRevealOverlay).evaluate().isEmpty &&
          find.byType(HistoryLocatorListView).evaluate().isEmpty &&
          container.read(historyLocatorProvider(null)).active == false) {
        break;
      }
      await tester.pump(const Duration(milliseconds: 50));
    }
    await tester.pump();

    expect(find.byType(HistoryRevealOverlay), findsNothing);
    expect(find.byType(HistoryLocatorListView), findsNothing);
    expect(find.byType(MasonryGridView), findsOneWidget);
    expect(container.read(historyLocatorProvider(null)).active, isFalse);
    expect(_searchScrollOffset(tester), closeTo(searchOffset, 0.01));
    expect(_locateButtonOf(28), findsOneWidget);
    expect(_returnButtonOf(28), findsNothing);
  });

  testWidgets('外壳返回直接切回搜索结果且不播放涟漪', (tester) async {
    setViewSize(tester, const Size(384, 700));
    final results = <History>[
      for (var id = 30; id >= 1; id--)
        testHistory(id: id, content: 'record $id'),
    ];
    final container = await _createContainer(db, searchResults: results);
    addTearDown(container.dispose);
    await _pumpHistoryPage(tester, container);

    await tester.drag(find.byType(MasonryGridView), const Offset(0, -80));
    await tester.pumpAndSettle();
    final searchOffset = _searchScrollOffset(tester);

    _pressLocate(tester, 28);
    await tester.pump();
    await _waitForLocated(tester, container);

    final notifier = container.read(historyLocatorProvider(null).notifier);
    notifier.requestExit();
    await tester.pump();
    expect(find.byType(HistoryRevealOverlay), findsNothing);
    await tester.pump(const Duration(milliseconds: 200));
    await tester.pump();

    expect(find.byType(HistoryLocatorListView), findsNothing);
    expect(find.byType(MasonryGridView), findsOneWidget);
    expect(container.read(historyLocatorProvider(null)).active, isFalse);
    expect(_searchScrollOffset(tester), closeTo(searchOffset, 0.01));
    expect(_locateButtonOf(28), findsOneWidget);
  });

  testWidgets('定位态内删除与置顶事件更新列表且保持原始时间线顺序', (tester) async {
    setViewSize(tester, const Size(384, 700));
    final target = (await db.historyDao.getById(15))!;
    final container = await _createContainer(db, searchResults: [target]);
    addTearDown(container.dispose);
    await _pumpHistoryPage(tester, container);

    _pressLocate(tester, 15);
    await tester.pump();
    await _waitForLocated(tester, container);

    final histories = container.read(historiesProvider.notifier)
        as FakeHistoriesNotifier;
    final before = container.read(historyLocatorProvider(null)).list;
    final beforeIds = before.map((item) => item.id).toList();

    final pinned = before.firstWhere((item) => item.id == 16).copyWith(top: true);
    histories.addDelta(
      HistoryDeltaEvent(history: pinned, operation: OpMethod.update),
    );
    await tester.pump();
    await tester.pump();

    final afterPin = container.read(historyLocatorProvider(null)).list;
    expect(afterPin.map((item) => item.id).toList(), beforeIds);
    expect(afterPin.firstWhere((item) => item.id == 16).top, isTrue);
    expect(tester.widget<HistoryCard>(_cardOf(16)).history.top, isTrue);

    final removed = before.firstWhere((item) => item.id == 15);
    histories.addDelta(
      HistoryDeltaEvent(history: removed, operation: OpMethod.delete),
    );
    await tester.pump();
    await tester.pump();

    final afterDelete = container.read(historyLocatorProvider(null)).list;
    expect(afterDelete.length, before.length - 1);
    expect(afterDelete.any((item) => item.id == 15), isFalse);
    expect(find.byType(HistoryCard).evaluate().any(
          (element) =>
              (element.widget as HistoryCard).history.id == 15,
        ),
        isFalse);
    for (var i = 1; i < afterDelete.length; i++) {
      expect(afterDelete[i - 1].id, greaterThan(afterDelete[i].id));
    }
  });

  testWidgets('小屏详情面板「更多」点击定位后关闭面板并进入定位态', (tester) async {
    setViewSize(tester, const Size(384, 700));
    final target = (await db.historyDao.getById(15))!;
    final container = await _createContainer(db, searchResults: [target]);
    addTearDown(container.dispose);
    await _pumpHistoryPage(tester, container);

    tester.widget<CCard>(find.byType(CCard).first).onTap!();
    await tester.pumpAndSettle();
    expect(find.byType(HistoryDetailSheet), findsOneWidget);

    final moreButton = find.descendant(
      of: find.byType(HistoryDetailSheet),
      matching: find.byWidgetPredicate(
        (widget) => widget is CIconButton && widget.tooltip == l10n.more,
      ),
    );
    await tester.tap(moreButton);
    await tester.pumpAndSettle();
    expect(find.text(l10n.historyLocateAction), findsOneWidget);
    await tester.tap(find.text(l10n.historyLocateAction));
    await tester.pump();

    for (var i = 0; i < 80; i++) {
      await tester.runAsync(() async {
        await Future<void>.delayed(const Duration(milliseconds: 10));
      });
      await tester.pump(const Duration(milliseconds: 120));
      final state = container.read(historyLocatorProvider(null));
      final locked = find.byWidgetPredicate(
        (widget) => widget is AbsorbPointer && widget.absorbing,
      );
      if (state.presented &&
          state.initialLoadCompleted &&
          find.byType(HistoryDetailSheet).evaluate().isEmpty &&
          find.byType(HistoryLocatorListView).evaluate().isNotEmpty &&
          find.byType(HistoryLocatorStage).evaluate().isEmpty &&
          find.byType(HistoryRevealOverlay).evaluate().isEmpty &&
          locked.evaluate().isEmpty) {
        break;
      }
    }
    expect(find.byType(HistoryDetailSheet), findsNothing);
    expect(find.byType(HistoryLocatorListView), findsOneWidget);
    expect(find.byType(HistoryRevealOverlay), findsNothing);
  });

  testWidgets('定位态滚动到两端继续加载更新与更早记录', (tester) async {
    setViewSize(tester, const Size(384, 700));
    for (var id = 31; id <= 120; id++) {
      await db.historyDao.add(testHistory(id: id, content: 'record $id'));
    }
    final target = (await db.historyDao.getById(60))!;
    final container = await _createContainer(db, searchResults: [target]);
    addTearDown(container.dispose);
    await _pumpHistoryPage(tester, container);

    _pressLocate(tester, 60);
    await tester.pump();
    await _waitForLocated(tester, container);
    expect(container.read(historyLocatorProvider(null)).list.length, 101);

    final scrollable = find
        .descendant(
          of: find.byType(HistoryLocatorListView),
          matching: find.byWidgetPredicate(
            (widget) =>
                widget is Scrollable &&
                widget.axisDirection == AxisDirection.down,
          ),
        )
        .first;
    final position = tester.state<ScrollableState>(scrollable).position;

    position.jumpTo(0);
    await tester.pump();
    for (var i = 0; i < 50; i++) {
      await tester.runAsync(() async {
        await Future<void>.delayed(const Duration(milliseconds: 5));
      });
      await tester.pump();
      if (container.read(historyLocatorProvider(null)).list.length == 111) {
        break;
      }
    }
    var state = container.read(historyLocatorProvider(null));
    expect(state.list.length, 111);
    expect(state.list.first.id, 120);
    expect(state.hasNewer, isFalse);

    position.jumpTo(position.maxScrollExtent);
    await tester.pump();
    for (var i = 0; i < 50; i++) {
      await tester.runAsync(() async {
        await Future<void>.delayed(const Duration(milliseconds: 5));
      });
      await tester.pump();
      if (container.read(historyLocatorProvider(null)).list.length == 120) {
        break;
      }
    }
    state = container.read(historyLocatorProvider(null));
    expect(state.list.length, 120);
    expect(state.list.last.id, 1);
    expect(state.hasOlder, isFalse);
    for (var i = 1; i < state.list.length; i++) {
      expect(state.list[i - 1].id, greaterThan(state.list[i].id));
    }
  });

  testWidgets('大屏定位态展示返回按钮与标题，顶部返回直接切回搜索结果', (tester) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.windows;
    addTearDown(() => debugDefaultTargetPlatformOverride = null);
    setViewSize(tester, const Size(1000, 700));
    final target = (await db.historyDao.getById(15))!;
    final container = await _createContainer(db, searchResults: [target]);
    addTearDown(container.dispose);
    await _pumpHistoryPage(tester, container);
    expect(find.byType(HistoryLocatorHeader), findsNothing);

    _pressLocate(tester, 15);
    await tester.pump();
    await _waitForLocated(tester, container);

    expect(find.byType(HistoryLocatorHeader), findsOneWidget);
    expect(find.text(l10n.historyLocateTitle), findsOneWidget);
    expect(find.byType(AppBarBackButton), findsOneWidget);
    expect(find.byType(HistoryLocatorListView), findsOneWidget);

    await tester.tap(find.byType(AppBarBackButton));
    await tester.pump();
    expect(find.byType(HistoryRevealOverlay), findsNothing);
    for (var i = 0; i < 20; i++) {
      if (find.byType(HistoryLocatorListView).evaluate().isEmpty &&
          container.read(historyLocatorProvider(null)).active == false) {
        break;
      }
      await tester.pump(const Duration(milliseconds: 50));
    }
    expect(find.byType(HistoryLocatorListView), findsNothing);
    expect(find.byType(MasonryGridView), findsOneWidget);
    expect(container.read(historyLocatorProvider(null)).active, isFalse);
  });

  testWidgets('系统返回在定位态直接切回搜索结果', (tester) async {
    setViewSize(tester, const Size(384, 700));
    final target = (await db.historyDao.getById(15))!;
    final container = await _createContainer(db, searchResults: [target]);
    addTearDown(container.dispose);
    await _pumpHistoryPage(tester, container);

    _pressLocate(tester, 15);
    await tester.pump();
    await _waitForLocated(tester, container);

    await tester.binding.handlePopRoute();
    await tester.pump();
    expect(find.byType(HistoryRevealOverlay), findsNothing);
    await tester.pump(const Duration(milliseconds: 200));
    await tester.pump();
    expect(find.byType(HistoryLocatorListView), findsNothing);
    expect(find.byType(MasonryGridView), findsOneWidget);
    expect(container.read(historyLocatorProvider(null)).active, isFalse);
  });

  testWidgets('大屏多列时首批加载按目标所在网格列对齐数量', (tester) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.windows;
    addTearDown(() => debugDefaultTargetPlatformOverride = null);
    setViewSize(tester, const Size(1000, 700));
    for (var id = 31; id <= 120; id++) {
      await db.historyDao.add(testHistory(id: id, content: 'record $id'));
    }
    final target = (await db.historyDao.getById(59))!;
    final above = (await db.historyDao.getById(120))!;
    final notifier = _RecordingLocatorNotifier();
    final container = await _createContainer(
      db,
      searchResults: [above, target],
      locatorOverride: () => notifier,
    );
    addTearDown(container.dispose);
    await _pumpHistoryPage(tester, container);
    final listWidth = tester.getSize(find.byType(ClipListView).first).width;
    final columns = historyGridColumnCount(
      compact: false,
      grid: true,
      maxWidth: listWidth,
    );
    expect(columns, greaterThanOrEqualTo(2));

    _pressLocate(tester, 59);
    await tester.pump();
    final searchRect = _cardRect(tester, 59);
    await _pumpUntil(
      tester,
      () => find.byType(HistoryLocatorStage).evaluate().isNotEmpty,
    );
    final stage = tester.widget<HistoryLocatorStage>(
      find.byType(HistoryLocatorStage),
    );
    expect(stage.columns, columns);
    // 揭示阶段已展示定位态标题栏，避免动画结束后标题才出现。
    expect(find.byType(HistoryLocatorHeader), findsOneWidget);
    expect(find.text(l10n.historyLocateTitle), findsOneWidget);
    final stageCards = find.descendant(
      of: find.byType(HistoryLocatorStage),
      matching: find.byType(HistoryCard),
    );
    final stageLefts = <double>{};
    for (final card in tester.widgetList<HistoryCard>(stageCards)) {
      stageLefts.add(tester.getRect(find.byWidget(card)).left);
    }
    expect(stageLefts.length, columns);
    final stageTargetRect = _cardRect(tester, 59);
    expect(stageTargetRect.left, closeTo(searchRect.left, 0.01));
    expect(stageTargetRect.top, closeTo(searchRect.top, 0.01));
    await _waitForLocated(tester, container);

    final expectedColumn = 1 % columns;
    expect(notifier.lastNewerCount! % columns, expectedColumn);
    expect(
      (notifier.lastNewerCount! + 1 + notifier.lastOlderCount!) % columns,
      0,
    );
    expect(notifier.lastNewerCount, inInclusiveRange(1, 50));
    expect(notifier.lastOlderCount, inInclusiveRange(1, 50));
    // 大屏结算后目标仍落回原搜索位置，不因首次定位丢失或偏移。
    final settledRect = _cardRect(tester, 59);
    expect(settledRect.left, closeTo(searchRect.left, 1.0));
    expect(settledRect.top, closeTo(searchRect.top, 1.0));
  });
}
