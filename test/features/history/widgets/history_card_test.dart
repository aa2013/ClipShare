import 'package:clipshare/core/database/app_database.dart';
import 'package:clipshare/core/services/device/device_provider.dart';
import 'package:clipshare/core/services/script/script_provider.dart';
import 'package:clipshare/core/services/tag/tag_provider.dart';
import 'package:clipshare/features/history/enums/history_card_menu_action.dart';
import 'package:clipshare/features/history/widgets/card/history_card.dart';
import 'package:clipshare/features/history/widgets/card/history_card_header.dart';
import 'package:clipshare/features/history/widgets/copy_icon_button.dart';
import 'package:clipshare/features/history/widgets/history_menu.dart';
import 'package:clipshare/l10n/gen/app_localizations_en.dart';
import 'package:clipshare/l10n/l10n_global.dart';
import 'package:clipshare/shared/widgets/card_select_mark.dart';
import 'package:clipshare_ui/clipshare_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../helpers/history_notifier_fakes.dart';

/// 一条内容为 hello 的文本记录。
History _history() => testHistory(content: 'hello');

/// 右键的双击判定间隔，超过它单击动作才会触发。
const _rightClickDelay = Duration(milliseconds: 250);

/// 预取设备/标签数据态后再挂载，避免卡片头部首帧读到加载态。
Future<void> _pump(WidgetTester tester, Widget child) async {
  final container = ProviderContainer(
    overrides: [
      deviceProvider.overrideWith(FakeDeviceNotifier.new),
      tagProvider.overrideWith(FakeTagNotifier.new),
      scriptsProvider.overrideWith(FakeScriptsNotifier.new),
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
          body: Center(
            child: SizedBox(width: 360, child: child),
          ),
        ),
      ),
    ),
  );
}

void main() {
  group('shouldWrapSlidable', () {
    test('移动端任何状态都用滑动容器包裹，不挂原生拖拽', () {
      expect(
        shouldWrapSlidable(mobilePlatform: true, selectMode: false),
        isTrue,
      );
      expect(
        shouldWrapSlidable(mobilePlatform: true, selectMode: true),
        isTrue,
      );
    });

    test('桌面端仅多选态包裹用于滑动补选，非多选态保留原生拖拽', () {
      expect(
        shouldWrapSlidable(mobilePlatform: false, selectMode: false),
        isFalse,
      );
      expect(
        shouldWrapSlidable(mobilePlatform: false, selectMode: true),
        isTrue,
      );
    });
  });

  group('HistoryCardHeader 多选态', () {
    testWidgets('非多选态展示复制钮且无勾选标记', (tester) async {
      await _pump(tester, HistoryCardHeader(history: _history()));

      expect(find.byType(CopyIconButton), findsOneWidget);
      expect(find.byType(CardSelectMark), findsNothing);
    });

    testWidgets('多选未选态显示淡圆占位并让位操作钮', (tester) async {
      await _pump(
        tester,
        HistoryCardHeader(history: _history(), selectMode: true),
      );

      expect(find.byType(CardSelectMark), findsOneWidget);
      expect(find.byIcon(Icons.check), findsNothing);
      expect(find.byType(CopyIconButton), findsNothing);
    });

    testWidgets('多选选中态显示勾', (tester) async {
      await _pump(
        tester,
        HistoryCardHeader(
          history: _history(),
          selectMode: true,
          selected: true,
        ),
      );

      expect(find.byType(CardSelectMark), findsOneWidget);
      expect(find.byIcon(Icons.check), findsOneWidget);
    });

    testWidgets('搜索态展示定位按钮且位于复制按钮左侧', (tester) async {
      var pressed = 0;
      await _pump(
        tester,
        HistoryCardHeader(
          history: _history(),
          onLocatePressed: () => pressed++,
        ),
      );

      final locateButton = find.byWidgetPredicate(
        (widget) =>
            widget is CIconButton &&
            widget.icon is Icon &&
            (widget.icon as Icon).icon == Icons.my_location_rounded,
      );
      expect(locateButton, findsOneWidget);
      expect(find.byType(CopyIconButton), findsOneWidget);
      expect(
        tester.getRect(locateButton).right,
        lessThanOrEqualTo(tester.getRect(find.byType(CopyIconButton)).left),
      );
      await tester.tap(locateButton);
      await tester.pump();
      expect(pressed, 1);
    });

    testWidgets('定位态展示返回按钮并替代定位按钮', (tester) async {
      var returned = 0;
      await _pump(
        tester,
        HistoryCardHeader(
          history: _history(),
          onLocatePressed: () {},
          onReturnPressed: () => returned++,
        ),
      );

      final returnButton = find.byWidgetPredicate(
        (widget) =>
            widget is CIconButton &&
            widget.icon is Icon &&
            (widget.icon as Icon).icon == Icons.arrow_back_rounded,
      );
      expect(returnButton, findsOneWidget);
      expect(find.byIcon(Icons.my_location_rounded), findsNothing);
      await tester.tap(returnButton);
      await tester.pump();
      expect(returned, 1);
    });

    testWidgets('未提供回调时不展示定位按钮', (tester) async {
      await _pump(tester, HistoryCardHeader(history: _history()));

      expect(find.byIcon(Icons.my_location_rounded), findsNothing);
    });

    testWidgets('多选态隐藏定位与返回按钮', (tester) async {
      await _pump(
        tester,
        HistoryCardHeader(
          history: _history(),
          selectMode: true,
          onLocatePressed: () {},
          onReturnPressed: () {},
        ),
      );

      expect(find.byIcon(Icons.my_location_rounded), findsNothing);
      expect(find.byIcon(Icons.arrow_back_rounded), findsNothing);
    });
  });

  group('HistoryCard 多选态', () {
    testWidgets('选中卡铺品牌淡底且禁用右键菜单', (tester) async {
      await _pump(
        tester,
        HistoryCard(
          history: _history(),
          selectMode: true,
          selected: true,
          onMenuSelected: (_) {},
        ),
      );
      await tester.pumpAndSettle();

      final context = tester.element(find.byType(HistoryCard));
      final colors = context.appColors;
      final card = tester.widget<CCard>(find.byType(CCard));
      // 选中底色取 brand-soft 55%，与原型一致
      expect(card.color, colors.brandSoft.withValues(alpha: 0.55));
      expect(find.byType(CardSelectMark), findsOneWidget);
      expect(
        find.byWidgetPredicate(
          (widget) => widget is GestureDetector && widget.onSecondaryTapDown != null,
        ),
        findsNothing,
      );
    });

    testWidgets('未选中卡不铺品牌淡底', (tester) async {
      await _pump(
        tester,
        HistoryCard(
          history: _history(),
          selectMode: true,
          onMenuSelected: (_) {},
        ),
      );
      await tester.pumpAndSettle();

      final context = tester.element(find.byType(HistoryCard));
      final colors = context.appColors;
      final card = tester.widget<CCard>(find.byType(CCard));
      expect(
        card.color,
        isNot(colors.brandSoft.withValues(alpha: 0.55)),
      );
    });
  });

  group('HistoryCard 右键菜单', () {
    setUp(() {
      l10n = AppLocalizationsEn();
    });

    /// 在卡片上按下右键并等双击判定结束。
    Future<void> rightClick(WidgetTester tester) async {
      final detector = tester.widget<GestureDetector>(
        find.descendant(
          of: find.byType(HistoryCard),
          matching: find.byWidgetPredicate(
            (widget) =>
                widget is GestureDetector &&
                widget.onSecondaryTapDown != null,
          ),
        ),
      );
      const position = Offset(150, 150);
      detector.onSecondaryTapDown!(
        TapDownDetails(globalPosition: position),
      );
      await tester.pump(_rightClickDelay);
      await tester.pumpAndSettle();
    }

    testWidgets('菜单项与详情面板的「更多」共用同一份清单，点选回传对应动作', (tester) async {
      final actions = <HistoryCardMenuAction>[];
      await _pump(
        tester,
        HistoryCard(history: _history(), onMenuSelected: actions.add),
      );
      await tester.pumpAndSettle();

      await rightClick(tester);

      final menu = find.byType(CContextMenuPanel);
      final labels = tester
          .widget<CContextMenuPanel>(menu)
          .entries
          .map((entry) => entry.label);
      expect(labels, [
        l10n.topUp,
        l10n.segmentWords,
        l10n.copyContent,
        l10n.customScripts,
        l10n.resyncRecord,
        l10n.tagsManagement,
        l10n.modifyContent,
        l10n.delete,
      ]);

      await tester.tap(find.text(l10n.delete));
      await tester.pumpAndSettle();

      expect(actions, [HistoryCardMenuAction.delete]);
      expect(menu, findsNothing);
    });

    testWidgets('搜索态右键菜单展示定位入口并回传定位动作', (tester) async {
      final actions = <HistoryCardMenuAction>[];
      await _pump(
        tester,
        HistoryCard(
          history: _history(),
          onMenuSelected: actions.add,
          menuOptions: const HistoryMenuOptions(showLocate: true),
        ),
      );
      await tester.pumpAndSettle();

      await rightClick(tester);
      final labels = tester
          .widget<CContextMenuPanel>(find.byType(CContextMenuPanel))
          .entries
          .map((entry) => entry.label)
          .toList();
      expect(labels.first, l10n.historyLocateAction);

      await tester.tap(find.text(l10n.historyLocateAction));
      await tester.pumpAndSettle();
      expect(actions, [HistoryCardMenuAction.locate]);
    });

    testWidgets('定位态右键菜单展示返回搜索结果且不展示定位入口', (tester) async {
      final actions = <HistoryCardMenuAction>[];
      await _pump(
        tester,
        HistoryCard(
          history: _history(),
          onMenuSelected: actions.add,
          menuOptions: const HistoryMenuOptions(showReturnToSearch: true),
        ),
      );
      await tester.pumpAndSettle();

      await rightClick(tester);
      final labels = tester
          .widget<CContextMenuPanel>(find.byType(CContextMenuPanel))
          .entries
          .map((entry) => entry.label)
          .toList();
      expect(labels.first, l10n.historyReturnToSearch);
      expect(labels, isNot(contains(l10n.historyLocateAction)));

      await tester.tap(find.text(l10n.historyReturnToSearch));
      await tester.pumpAndSettle();
      expect(actions, [HistoryCardMenuAction.returnToSearch]);
    });
  });

  group('HistoryCard 双击', () {
    setUp(() {
      l10n = AppLocalizationsEn();
    });

    testWidgets('提供双击回调时桌面端双击触发回调且不触发单击', (tester) async {
      var taps = 0;
      var doubleTaps = 0;
      await _pump(
        tester,
        HistoryCard(
          history: _history(),
          onTap: () => taps++,
          onDoubleTap: () => doubleTaps++,
          onMenuSelected: (_) {},
        ),
      );
      await tester.pumpAndSettle();

      // 两次点击落在 200ms 双击判定间隔内。
      await tester.tap(find.byType(HistoryCard));
      await tester.pump(const Duration(milliseconds: 100));
      await tester.tap(find.byType(HistoryCard));
      await tester.pump(const Duration(milliseconds: 250));

      expect(doubleTaps, 1);
      expect(taps, 0);
    });

    testWidgets('未提供双击回调时单击立即触发', (tester) async {
      var taps = 0;
      await _pump(
        tester,
        HistoryCard(
          history: _history(),
          onTap: () => taps++,
          onMenuSelected: (_) {},
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byType(HistoryCard));
      await tester.pump();

      expect(taps, 1);
    });
  });
}