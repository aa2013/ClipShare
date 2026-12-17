import 'package:clipshare/core/database/app_database.dart';
import 'package:clipshare/core/services/clipboard/clipboard_source_provider.dart';
import 'package:clipshare/core/services/device/device_provider.dart';
import 'package:clipshare/core/services/tag/tag_provider.dart';
import 'package:clipshare/core/settings/preference/preference_settings.dart';
import 'package:clipshare/core/settings/preference/preference_settings_provider.dart';
import 'package:clipshare/core/settings/quick_bar/quick_bar_config.dart';
import 'package:clipshare/core/settings/quick_bar/quick_bar_config_provider.dart';
import 'package:clipshare/features/history/pages/history_page.dart';
import 'package:clipshare/features/history/providers/history_provider.dart';
import 'package:clipshare/features/history/providers/search_provider.dart';
import 'package:clipshare/features/history/widgets/card/history_card.dart';
import 'package:clipshare/features/history/widgets/history_list_view.dart';
import 'package:clipshare/features/history/widgets/history_multi_selection_controller.dart';
import 'package:clipshare/l10n/gen/app_localizations_en.dart';
import 'package:clipshare/l10n/l10n_global.dart';
import 'package:clipshare/shared/constants/ui_constants.dart';
import 'package:clipshare_ui/clipshare_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_staggered_grid_view/src/widgets/masonry_grid_view.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../helpers/history_notifier_fakes.dart';
import '../../../helpers/search_notifier_fakes.dart';

/// 小屏固定视口，与原型的小屏容器同尺寸。
const _compactSize = Size(384, 679);

/// 超出小屏阈值的固定视口。
const _wideSize = Size(1000, 600);

/// 两条文本历史，id 降序即展示顺序。
List<History> _histories() {
  return [
    for (final id in [1, 2])
      testHistory(id: id, content: 'hello $id'),
  ];
}

/// 足够多的历史，让列表内容超出小屏视口、可以产生持续滚动。
List<History> _manyHistories() {
  return [
    for (var id = 1; id <= 12; id++)
      testHistory(id: id, content: 'hello $id'),
  ];
}

/// 以替身渲染整页，预取数据态后再挂载，避免首帧读到加载态。
Future<void> _pumpPage(
  WidgetTester tester, {
  List<History>? histories,
  QuickBarConfig? quickBar,
  bool useBlur = false,
  bool quickBarAutoWidth = false,
}) async {
  final items = histories ?? _histories();
  final container = ProviderContainer(
    overrides: [
      deviceProvider.overrideWith(FakeDeviceNotifier.new),
      tagProvider.overrideWith(FakeTagNotifier.new),
      clipboardSourceProvider.overrideWith(FakeClipboardSourceNotifier.new),
      historiesProvider.overrideWith(
        () => FakeHistoriesNotifier(items),
      ),
      searchProvider(null).overrideWith(FakeSearchNotifier.new),
      // 类别快捷区读取快捷栏配置，测试中固定默认条目避免触库。
      quickBarConfigProvider.overrideWith(
        (ref) async => quickBar ?? QuickBarConfig.defaults,
      ),
      preferenceSettingsProvider.overrideWith(
        (ref) async => PreferenceSettings(
          quickBarOverlayAutoWidth: quickBarAutoWidth,
        ),
      ),
    ],
  );
  addTearDown(container.dispose);
  await container.read(deviceProvider.future);
  await container.read(tagProvider.future);
  await container.read(clipboardSourceProvider.future);
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: MaterialApp(
        theme: CTheme.light(material: CMaterialConfig(useBlur: useBlur)),
        home: const Scaffold(body: HistoryPage()),
      ),
    ),
  );
  await tester.pump();
}

/// 相邻两张卡片的垂直间距。
double _cardGap(WidgetTester tester) {
  final cards = find.byType(HistoryCard);
  final first = tester.getRect(cards.at(0));
  final second = tester.getRect(cards.at(1));
  return second.top - first.bottom;
}

void main() {
  setUp(() {
    l10n = AppLocalizationsEn();
  });

  group('历史列表留白', () {
    testWidgets('小屏：浮层限制在页面留白内，开启自适应宽度时收敛到完整条目', (tester) async {
      setViewSize(tester, _compactSize);
      await _pumpPage(tester, quickBarAutoWidth: true);

      // 顶部预留 = 浮层上间距 8 + 面板高 36 + 浮层下间距 8。
      final grid = tester.widget<MasonryGridView>(find.byType(MasonryGridView));
      expect(
        grid.padding,
        const EdgeInsets.fromLTRB(16, 52, 16, compactBottomNavInset),
      );

      // 默认条目宽度超过一屏：开启自适应后，面板宽度收敛到完整 chip 边界并保持居中。
      final panel = tester.getRect(find.byKey(HistoryPage.quickBarPanelKey));
      expect(panel.top, 8);
      expect(panel.height, 36);
      expect(panel.left, greaterThanOrEqualTo(16));
      expect(panel.right, lessThanOrEqualTo(_compactSize.width - 16));
      expect(panel.center.dx, closeTo(_compactSize.width / 2, 0.01));
      expect(panel.width, lessThan(_compactSize.width - 32));

      final firstCard = tester.getRect(find.byType(HistoryCard).first);
      expect(firstCard.top, 52);
      expect(firstCard.left, 16);
      expect(firstCard.right, _compactSize.width - 16);
      // chip 的外侧间距与两端渐隐同宽，滚动时首尾 chip 从渐隐区淡出。
      // 列表在 Stack 中先于浮层，需限定在面板内查找快捷 chip。
      final chips = find.descendant(
        of: find.byKey(HistoryPage.quickBarPanelKey),
        matching: find.byType(CChip),
      );
      // 面板右缘对齐最后一个完整 chip 的外侧留白，不把 chip 裁成半截。
      var lastWholeRight = 0.0;
      for (var i = 0; i < chips.evaluate().length; i++) {
        final chipRect = tester.getRect(chips.at(i));
        final fullyInside = chipRect.right <= panel.right + 0.01;
        // 只允许渐隐带内的残余露出。
        final insideFade = chipRect.left >= panel.right - 4 - 0.01;
        expect(fullyInside || insideFade, isTrue);
        if (fullyInside) {
          lastWholeRight = chipRect.right;
        }
      }
      expect(panel.right - lastWholeRight, closeTo(4, 0.01));
      final firstChip = tester.getRect(chips.first);
      expect(firstChip.left, panel.left + 4);
      // 水平留白与垂直留白一致，内外胶囊端点同心。
      expect(firstChip.left - panel.left, closeTo(firstChip.top - panel.top, 0.5));
      // 选中项为全圆胶囊，高度由文字行高与 6 的垂直内边距决定。
      final selectedChip = tester.widget<CChip>(
        find.widgetWithText(CChip, l10n.allHistoryContentType),
      );
      expect(
        selectedChip.borderRadius,
        const BorderRadius.all(Radius.circular(999)),
      );
      expect(
        selectedChip.padding,
        const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      );
      expect(firstChip.height, inInclusiveRange(27.5, 28.5));
      expect(_cardGap(tester), 8);
    });

    testWidgets('小屏：默认关闭自适应宽度时面板占满两侧留白', (tester) async {
      setViewSize(tester, _compactSize);
      await _pumpPage(tester);

      // 默认条目宽度超过一屏，未开启自适应时面板占满两侧留白。
      final panel = tester.getRect(find.byKey(HistoryPage.quickBarPanelKey));
      expect(panel.left, 16);
      expect(panel.right, _compactSize.width - 16);
      final chips = find.descendant(
        of: find.byKey(HistoryPage.quickBarPanelKey),
        matching: find.byType(CChip),
      );
      final lastChip = tester.getRect(chips.at(chips.evaluate().length - 1));
      expect(lastChip.right, greaterThan(panel.right));
    });

    testWidgets('小屏：快捷项不足一屏时玻璃面板随内容收缩并居中', (tester) async {
      setViewSize(tester, _compactSize);
      // 仅「全部」一项：内容宽度小于面板内宽，用于验证面板与 chip 行都居中。
      // 开启模糊走 Stack 着色路径，覆盖玻璃着色层未撑满面板时内容偏上的回归。
      await _pumpPage(
        tester,
        quickBar: const QuickBarConfig(
          version: QuickBarConfig.initialVersion,
          items: [],
        ),
        useBlur: true,
      );

      final panel = tester.getRect(find.byKey(HistoryPage.quickBarPanelKey));
      // 面板宽度跟随内容，不再占满两侧留白，且保持页面水平居中。
      expect(panel.width, lessThan(_compactSize.width - 32));
      expect(panel.center.dx, closeTo(_compactSize.width / 2, 0.01));
      final row = tester.getRect(
        find.descendant(
          of: find.byKey(HistoryPage.quickBarPanelKey),
          matching: find.byType(CChipRow),
        ),
      );
      // 面板宽度即 chip 行宽度，chip 行在面板内水平居中。
      expect(row.width, closeTo(panel.width, 0.01));
      expect(row.center.dx, closeTo(panel.center.dx, 0.01));
      // 玻璃着色层随内容撑满面板，chip 行在面板内垂直居中。
      expect(row.center.dy, closeTo(panel.center.dy, 0.01));
      expect(row.height, lessThan(panel.height));
      // 着色层与面板同尺寸，避免下半截只剩模糊层形成第二层底色。
      final glassContent = tester.getSize(
        find
            .descendant(
              of: find.byKey(HistoryPage.quickBarPanelKey),
              matching: find.byType(DecoratedBox),
            )
            .first,
      );
      expect(glassContent, panel.size);
    });

    testWidgets('小屏：快捷浮层固定，列表可滚到浮层下方', (tester) async {
      setViewSize(tester, _compactSize);
      await _pumpPage(tester, histories: _manyHistories());

      final panelBefore = tester.getRect(
        find.byKey(HistoryPage.quickBarPanelKey),
      );
      final firstCardBefore = tester.getRect(find.byType(HistoryCard).first);
      expect(firstCardBefore.top, 52);

      await tester.drag(find.byType(MasonryGridView), const Offset(0, -80));
      await tester.pumpAndSettle();

      // 浮层位置不随列表滚动变化。
      expect(
        tester.getRect(find.byKey(HistoryPage.quickBarPanelKey)),
        panelBefore,
      );
      final firstCardAfter = tester.getRect(find.byType(HistoryCard).first);
      expect(firstCardAfter.top, lessThan(firstCardBefore.top));
      // 首卡下缘越过面板顶边，说明列表从浮层底下穿过。
      expect(firstCardAfter.bottom, greaterThan(panelBefore.top));
    });

    testWidgets('小屏多选：数量条与卡片左对齐', (tester) async {
      setViewSize(tester, _compactSize);
      await _pumpPage(tester);

      // 测试宿主下卡片的长按不会进入多选，这里直接触发卡片的长按回调。
      tester.widget<CCard>(find.byType(CCard).first).onLongPress!();
      await tester.pump();

      // 多选数量条计入预留：52 + 间距 8 + 胶囊高 28。
      final grid = tester.widget<MasonryGridView>(find.byType(MasonryGridView));
      expect(
        grid.padding,
        const EdgeInsets.fromLTRB(16, 88, 16, compactBottomNavInset),
      );

      final countText = find.text(l10n.historySelectedOf(1, _histories().length));
      expect(countText, findsOneWidget);
      // 数量条为独立玻璃胶囊：宽度随文字收缩，胶囊与卡片左边对齐，文字按水平内边距缩进。
      final pill = tester.getRect(
        find.ancestor(of: countText, matching: find.byType(CGlassSurface)),
      );
      expect(pill.left, 16);
      expect(pill.height, 28);
      expect(tester.getRect(countText).left, pill.left + 12);
    });

    testWidgets('大屏：卡片保留列间距与原卡片间距', (tester) async {
      setViewSize(tester, _wideSize);
      final container = ProviderContainer(
        overrides: [
          deviceProvider.overrideWith(FakeDeviceNotifier.new),
          tagProvider.overrideWith(FakeTagNotifier.new),
        ],
      );
      addTearDown(container.dispose);
      await container.read(deviceProvider.future);
      await container.read(tagProvider.future);
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            theme: CTheme.light(material: const CMaterialConfig(useBlur: false)),
            home: Scaffold(
              body: ClipListView(
                list: _histories(),
                selectionController: HistoryMultiSelectionController(),
                onLoadMoreData: () async {},
                onRefresh: () async {},
                padding: const EdgeInsets.only(right: 2),
              ),
            ),
          ),
        ),
      );
      await tester.pump();

      final firstCard = tester.getRect(find.byType(HistoryCard).first);
      expect(firstCard.left, 2);
      expect(_cardGap(tester), 12);
    });
  });
}
