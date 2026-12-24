import 'package:clipshare/core/constants/platform_constants.dart';
import 'package:clipshare/core/database/app_database.dart';
import 'package:clipshare/core/database/app_database_provider.dart';
import 'package:clipshare/core/services/clipboard/clipboard_source_provider.dart';
import 'package:clipshare/core/services/device/device_provider.dart';
import 'package:clipshare/core/services/device/local_device_info_provider.dart';
import 'package:clipshare/core/services/script/script_provider.dart';
import 'package:clipshare/core/services/tag/tag_provider.dart';
import 'package:clipshare/core/services/transport/message_sync/sync_push_provider.dart';
import 'package:clipshare/core/settings/quick_bar/quick_bar_config.dart';
import 'package:clipshare/core/settings/quick_bar/quick_bar_config_provider.dart';
import 'package:clipshare/features/history/enums/history_card_menu_action.dart';
import 'package:clipshare/features/history/pages/history_page.dart';
import 'package:clipshare/features/history/pages/modify_content_page.dart';
import 'package:clipshare/features/history/providers/history_provider.dart';
import 'package:clipshare/features/history/providers/search_provider.dart';
import 'package:clipshare/features/history/widgets/app_icon.dart';
import 'package:clipshare/features/history/widgets/history_content_editor.dart';
import 'package:clipshare/features/history/widgets/history_detail_sheet.dart';
import 'package:clipshare/features/history/widgets/history_drawer_content.dart';
import 'package:clipshare/features/history/widgets/history_menu.dart';
import 'package:clipshare/l10n/gen/app_localizations_en.dart';
import 'package:clipshare/l10n/l10n_global.dart';
import 'package:clipshare/routing/app_routes.dart';
import 'package:clipshare/shared/extensions/context_extension.dart';
import 'package:clipshare/shared/models/history/module.dart';
import 'package:clipshare/shared/utils/dialog.dart';
import 'package:clipshare/shared/utils/toast.dart';
import 'package:clipshare_ui/clipshare_ui.dart';
import 'package:drift/drift.dart' show DatabaseConnection;
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../helpers/history_notifier_fakes.dart';
import '../../../helpers/search_notifier_fakes.dart';

/// 小屏固定视口，与原型的小屏容器同尺寸。
const _compactSize = Size(384, 679);

/// 超出小屏阈值的固定视口。
const _wideSize = Size(1400, 800);

/// 面板内缩：左右下各留 8。
const _sheetInset = 8.0;

/// 正文左缘：面板内缩 8 + 面板正文内边距 20 + 内容内边距 16。
const _contentLeft = 44.0;

/// 「更多」按钮右缘：视口宽 - 面板内缩 8 - 面板正文内边距 20 - 内容内边距 16。
const _moreRight = 340.0;

/// 面板顶到首行顶的距离：握把区 12 + 面板正文上内边距 16 + 内容上内边距 8。
const _headTop = 36.0;

/// 文本记录的操作菜单项文案，与卡片右键菜单一致，按展示顺序排列。
///
/// 全局 [l10n] 在用例开始时才赋值，因此写成取值时才求值的 getter。
List<String> get _textMenuLabels => [
  l10n.topUp,
  l10n.segmentWords,
  l10n.copyContent,
  l10n.customScripts,
  l10n.resyncRecord,
  l10n.tagsManagement,
  l10n.modifyContent,
  l10n.delete,
];

/// 小屏有来源时的菜单项文案。
List<String> get _textMenuWithSourceLabels => [
  l10n.topUp,
  l10n.segmentWords,
  l10n.copyContent,
  l10n.customScripts,
  l10n.resyncRecord,
  l10n.tagsManagement,
  l10n.clearSource,
  l10n.modifyContent,
  l10n.delete,
];

final _sheet = find.byType(HistoryDetailSheet);
final _panel = find.descendant(
  of: find.byType(CSheet),
  matching: find.byType(CSurfaceScope),
);
final _menu = find.byType(CContextMenuPanel);

/// 正文区域的滚动视图。
final _bodyScroll = find.descendant(
  of: find.byType(HistoryDrawerContentView),
  matching: find.byType(SingleChildScrollView),
);

/// 面板内的「更多」按钮。
final _moreButton = find.byWidgetPredicate(
  (widget) => widget is CIconButton && widget.tooltip == l10n.more,
);

/// 两条文本历史，id 降序即展示顺序。
List<History> _listItems() => [
  testHistory(id: 2),
  testHistory(id: 1),
];

/// 页面替身环境中可供断言的记录器。
class _PageFakes {
  _PageFakes({required this.histories, required this.syncPush});

  final FakeHistoriesNotifier histories;
  final FakeSyncPushNotifier syncPush;
}

/// 以替身渲染历史整页，并注册修改内容页路由；[withDatabase] 时把记录写入内存库。
Future<_PageFakes> _pumpPage(
  WidgetTester tester, {
  bool withDatabase = false,
}) async {
  final items = _listItems();
  final histories = FakeHistoriesNotifier(items);
  final syncPush = FakeSyncPushNotifier();
  AppDatabase? db;
  if (withDatabase) {
    db = AppDatabase(DatabaseConnection(NativeDatabase.memory()));
    addTearDown(db.close);
    for (final item in items) {
      await db.historyDao.add(item);
    }
  }
  final container = ProviderContainer(
    overrides: [
      deviceProvider.overrideWith(FakeDeviceNotifier.new),
      tagProvider.overrideWith(FakeTagNotifier.new),
      clipboardSourceProvider.overrideWith(FakeClipboardSourceNotifier.new),
      scriptsProvider.overrideWith(FakeScriptsNotifier.new),
      historiesProvider.overrideWith(() => histories),
      searchProvider(null).overrideWith(FakeSearchNotifier.new),
      localDeviceInfoProvider.overrideWith(
        (ref) async => fakeLocalDeviceInfo(),
      ),
      syncPushProvider.overrideWith(() => syncPush),
      // 类别快捷区读取快捷栏配置，测试中固定默认条目避免触库。
      quickBarConfigProvider.overrideWith((ref) async => QuickBarConfig.defaults),
      if (db != null) appDbProvider.overrideWith((ref) async => db!),
    ],
  );
  addTearDown(container.dispose);
  await container.read(deviceProvider.future);
  await container.read(tagProvider.future);
  await container.read(clipboardSourceProvider.future);
  await container.read(localDeviceInfoProvider.future);
  final router = GoRouter(
    routes: [
      GoRoute(
        path: '/',
        builder: (context, state) => const Scaffold(body: HistoryPage()),
      ),
      GoRoute(
        path: AppRoutes.modifyContent.path,
        name: AppRoutes.modifyContent.name,
        builder: (context, state) {
          final args = state.extra as ModifyContentRouteArgs;
          return ModifyContentPage(history: args.history);
        },
      ),
    ],
  );
  addTearDown(router.dispose);
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: MaterialApp.router(
        theme: CTheme.light(material: const CMaterialConfig(useBlur: false)),
        routerConfig: router,
        // 与应用一致：toast 宿主叠在导航器之上，提示能盖过面板
        builder: (context, child) => Stack(
          children: [
            child!,
            // 大屏顶部、小屏底部
            Align(
              alignment: context.isCompactScreen
                  ? Alignment.bottomCenter
                  : Alignment.topCenter,
              child: CToastHost(controller: toastController),
            ),
          ],
        ),
      ),
    ),
  );
  await tester.pump();
  return _PageFakes(histories: histories, syncPush: syncPush);
}

/// 触发首张卡片的点击，绕开卡片内的双击判定延时。
void _tapFirstCard(WidgetTester tester) {
  tester.widget<CCard>(find.byType(CCard).first).onTap!();
}

/// 点击「更多」并等待菜单入场。
Future<void> _openMoreMenu(WidgetTester tester) async {
  await tester.tap(_moreButton);
  await tester.pumpAndSettle();
}

/// 正文区域当前的滚动偏移。
double _bodyPixels(WidgetTester tester) {
  final scrollable = find.descendant(
    of: _bodyScroll,
    matching: find.byType(Scrollable),
  ).first;
  return tester.state<ScrollableState>(scrollable).position.pixels;
}

/// 当前菜单内的菜单项文案，按展示顺序。
List<String> _menuLabels(WidgetTester tester) {
  return tester
      .widget<CContextMenuPanel>(_menu)
      .entries
      .map((entry) => entry.label)
      .toList();
}

/// 提供指定来源应用信息的来源状态替身。
class _SourceNotifier extends ClipboardSourceNotifier {
  _SourceNotifier(this.appInfo);

  final AppInfo appInfo;

  @override
  Future<ClipboardSourceState> build() async {
    return ClipboardSourceState(
      appInfos: {appInfo.appId: appInfo},
      installedApps: const {},
    );
  }

  @override
  Future<void> removeNotUsed() async {}
}

/// 单独渲染面板：预取标签与来源数据态后再挂载，避免首帧读到加载态。
/// 菜单动作记入 [actions]；[onAction] 的返回值作为动作回传给面板的记录。
Future<void> _pumpSheet(
  WidgetTester tester,
  History history, {
  required List<HistoryCardMenuAction> actions,
  Map<int, Set<String>> tags = const {},
  History? Function(HistoryCardMenuAction action)? onAction,
  HistoryMenuOptions menuOptions = const HistoryMenuOptions(),
  ClipboardSourceNotifier Function()? sourceNotifier,
}) async {
  final container = ProviderContainer(
    overrides: [
      deviceProvider.overrideWith(FakeDeviceNotifier.new),
      tagProvider.overrideWith(() => FakeTagNotifier(tagsByHisId: tags)),
      clipboardSourceProvider.overrideWith(sourceNotifier ?? FakeClipboardSourceNotifier.new),
      scriptsProvider.overrideWith(FakeScriptsNotifier.new),
    ],
  );
  addTearDown(container.dispose);
  await container.read(tagProvider.future);
  await container.read(clipboardSourceProvider.future);
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: MaterialApp(
        theme: CTheme.light(material: const CMaterialConfig(useBlur: false)),
        home: Scaffold(
          body: Stack(
            fit: StackFit.expand,
            children: [
              HistoryDetailSheet(
                history: history,
                open: true,
                onClose: () {},
                menuOptions: menuOptions,
                onMenuSelected: (action, current) async {
                  actions.add(action);
                  return onAction?.call(action);
                },
              ),
            ],
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  setUp(() {
    l10n = AppLocalizationsEn();
  });

  /// 页面级用例统一收尾：关闭可能仍存活的面板，避免污染后续用例。
  Future<void> runPageTest(WidgetTester tester, Future<void> Function() body) async {
    try {
      await body();
    } finally {
      await dialogManager.closeAll();
      await tester.pumpAndSettle();
    }
  }

  group('面板内容', () {
    testWidgets('首行：来源图标、标签、添加标签入口与行末「更多」，内边距与原型一致', (tester) async {
      setViewSize(tester, _compactSize);
      await _pumpSheet(
        tester,
        testHistory(source: 'app-1'),
        actions: [],
        tags: const {
          1: {'work'},
        },
      );

      final panelRect = tester.getRect(_panel);
      final moreRect = tester.getRect(_moreButton);
      final textRect = tester.getRect(find.text('hello world').first);

      expect(find.byType(AppIcon), findsOneWidget);
      expect(find.text('#work'), findsOneWidget);
      expect(find.byIcon(Icons.add), findsOneWidget);
      expect(find.byIcon(Icons.share), findsNothing);
      expect(panelRect.left, _sheetInset);
      expect(panelRect.right, _compactSize.width - _sheetInset);
      expect(panelRect.bottom, _compactSize.height - _sheetInset);
      // 小屏不受面板宽度上限影响，上限只在窗口变宽后生效
      expect(tester.widget<CSheet>(find.byType(CSheet)).maxWidth, 640);
      expect(tester.getRect(find.byType(AppIcon)).left, _contentLeft);
      expect(moreRect.top, panelRect.top + _headTop);
      expect(moreRect.right, _moreRight);
      expect(textRect.left, _contentLeft);
      expect(textRect.top, moreRect.bottom + 12);
      // 面板不展示设备、时间与大小
      expect(find.text(l10n.device), findsNothing);
      expect(find.text(l10n.time), findsNothing);
      expect(find.text(l10n.wordCount), findsNothing);
    });

    testWidgets('无来源：展示「+ 来源」按钮，与「+ 标签」样式一致', (tester) async {
      setViewSize(tester, _compactSize);
      await _pumpSheet(
        tester,
        testHistory(),
        actions: [],
        tags: const {},
      );

      expect(find.byType(AppIcon), findsNothing);
      expect(find.byIcon(Icons.content_paste), findsNothing);
      // 无来源时展示与「+ 标签」一致的按钮，标签排在入口之后
      final sourceButton = find.widgetWithText(CButton, l10n.source);
      final addTagButton = find.widgetWithText(CButton, l10n.tags);
      expect(sourceButton, findsOneWidget);
      expect(addTagButton, findsOneWidget);
      expect(tester.getRect(sourceButton).left, _contentLeft);
      expect(find.descendant(of: sourceButton, matching: find.byIcon(Icons.add)), findsOneWidget);
      expect(tester.widget<CButton>(sourceButton).size, tester.widget<CButton>(addTagButton).size);
    });

    testWidgets('标签较多时自由换行，「更多」固定在首行行末不被挤压', (tester) async {
      setViewSize(tester, _compactSize);
      await _pumpSheet(
        tester,
        testHistory(),
        actions: [],
        tags: const {
          1: {'a', 'b', 'c', 'd', 'e', 'f', 'g', 'h'},
        },
      );

      final panelRect = tester.getRect(_panel);
      final moreRect = tester.getRect(_moreButton);
      final addButton = find.byWidgetPredicate(
        (widget) => widget is CIconButton && widget.tooltip == l10n.addTag,
      );
      final addRect = tester.getRect(addButton);
      final textRect = tester.getRect(find.text('hello world').first);

      expect(moreRect.top, panelRect.top + _headTop);
      expect(moreRect.right, _moreRight);
      // 添加标签入口被挤到后续行，全内容排在所有标签行之后
      expect(addRect.top, greaterThan(moreRect.bottom));
      expect(textRect.top, greaterThan(addRect.bottom));
      expect(textRect.left, _contentLeft);
    });

    testWidgets('面板贴底、下方放不下时：「更多」菜单翻到按钮上方并右缘对齐', (tester) async {
      setViewSize(tester, _compactSize);
      await _pumpSheet(tester, testHistory(), actions: []);
      await _openMoreMenu(tester);

      final moreRect = tester.getRect(_moreButton);
      final menuRect = tester.getRect(_menu);
      expect(menuRect.right, moreRect.right);
      expect(menuRect.bottom, moreRect.top - CContextMenuPanel.defaultAnchorGap);
    });

    testWidgets('内容较高、下方放得下时：「更多」菜单贴在按钮下方并右缘对齐', (tester) async {
      setViewSize(tester, _compactSize);
      await _pumpSheet(
        tester,
        testHistory(content: List.filled(12, 'line').join('\n')),
        actions: [],
      );
      await _openMoreMenu(tester);

      final moreRect = tester.getRect(_moreButton);
      final menuRect = tester.getRect(_menu);
      expect(menuRect.right, moreRect.right);
      expect(menuRect.top, moreRect.bottom + CContextMenuPanel.defaultAnchorGap);
    });

    testWidgets('菜单项与卡片右键菜单一致：含分词、重新同步、标签与删除', (tester) async {
      setViewSize(tester, _compactSize);
      await _pumpSheet(tester, testHistory(), actions: []);
      await _openMoreMenu(tester);

      expect(_menuLabels(tester), _textMenuLabels);
    });
    testWidgets('搜索态「更多」菜单展示定位入口并回传定位动作', (tester) async {
      setViewSize(tester, _compactSize);
      final actions = <HistoryCardMenuAction>[];
      await _pumpSheet(
        tester,
        testHistory(),
        actions: actions,
        menuOptions: const HistoryMenuOptions(showLocate: true),
      );
      await _openMoreMenu(tester);

      expect(_menuLabels(tester).first, l10n.historyLocateAction);
      await tester.tap(find.text(l10n.historyLocateAction));
      await tester.pumpAndSettle();
      expect(actions, [HistoryCardMenuAction.locate]);
    });

    testWidgets('定位态「更多」菜单展示返回搜索结果且不展示定位入口', (tester) async {
      setViewSize(tester, _compactSize);
      final actions = <HistoryCardMenuAction>[];
      await _pumpSheet(
        tester,
        testHistory(),
        actions: actions,
        menuOptions: const HistoryMenuOptions(showReturnToSearch: true),
      );
      await _openMoreMenu(tester);

      final labels = _menuLabels(tester);
      expect(labels.first, l10n.historyReturnToSearch);
      expect(labels, isNot(contains(l10n.historyLocateAction)));
      await tester.tap(find.text(l10n.historyReturnToSearch));
      await tester.pumpAndSettle();
      expect(actions, [HistoryCardMenuAction.returnToSearch]);
    });

    testWidgets('点选菜单项回调对应动作，菜单随点按收起', (tester) async {
      setViewSize(tester, _compactSize);
      final actions = <HistoryCardMenuAction>[];
      await _pumpSheet(tester, testHistory(), actions: actions);

      await _openMoreMenu(tester);
      await tester.tap(find.text(l10n.copyContent));
      await tester.pumpAndSettle();
      expect(actions, [HistoryCardMenuAction.copy]);
      expect(_menu, findsNothing);

      await _openMoreMenu(tester);
      await tester.tap(find.text(l10n.modifyContent));
      await tester.pumpAndSettle();
      expect(actions, [HistoryCardMenuAction.copy, HistoryCardMenuAction.modify]);
      expect(_menu, findsNothing);
    });

    testWidgets('置顶后菜单文案与图标随回传的记录切换', (tester) async {
      setViewSize(tester, _compactSize);
      await _pumpSheet(
        tester,
        testHistory(),
        actions: [],
        onAction: (action) =>
            action == HistoryCardMenuAction.top ? testHistory(top: true) : null,
      );
      await _openMoreMenu(tester);
      expect(find.byIcon(Icons.push_pin_outlined), findsOneWidget);

      await tester.tap(find.text(l10n.topUp));
      await tester.pumpAndSettle();
      await _openMoreMenu(tester);

      expect(find.text(l10n.cancelTopUp), findsOneWidget);
      expect(find.text(l10n.topUp), findsNothing);
      expect(find.byIcon(Icons.push_pin), findsOneWidget);
    });

    testWidgets('动作未回传记录时面板保持原状态', (tester) async {
      setViewSize(tester, _compactSize);
      await _pumpSheet(tester, testHistory(), actions: []);
      await _openMoreMenu(tester);

      await tester.tap(find.text(l10n.topUp));
      await tester.pumpAndSettle();
      await _openMoreMenu(tester);

      expect(find.text(l10n.topUp), findsOneWidget);
    });

    testWidgets('文件记录：不出分词、重新同步与修改内容，出打开文件与所在文件夹', (tester) async {
      setViewSize(tester, _compactSize);
      await _pumpSheet(
        tester,
        testHistory(type: .file, content: r'C:\tmp\a.txt'),
        actions: [],
      );
      await _openMoreMenu(tester);

      expect(find.text(l10n.segmentWords), findsNothing);
      expect(find.text(l10n.resyncRecord), findsNothing);
      expect(find.text(l10n.modifyContent), findsNothing);
      expect(find.text(l10n.openFile), findsOneWidget);
      expect(find.text(l10n.openFileFolder), findsOneWidget);
      expect(find.byIcon(Icons.share), findsOneWidget);
      // 文件是否可复制取决于运行平台：桌面端可复制，其余平台需有提取内容
      expect(
        find.text(l10n.copyContent),
        isDesktop ? findsOneWidget : findsNothing,
      );
    });

    testWidgets('短信记录：不出分词与修改内容', (tester) async {
      setViewSize(tester, _compactSize);
      await _pumpSheet(tester, testHistory(type: .sms), actions: []);
      await _openMoreMenu(tester);

      expect(find.text(l10n.segmentWords), findsNothing);
      expect(find.text(l10n.modifyContent), findsNothing);
    });

    testWidgets('超大文本：面板不整体滚动，正文占满剩余高度自行滚动', (tester) async {
      setViewSize(tester, _compactSize);
      await _pumpSheet(
        tester,
        testHistory(
          content: 'a' * (HistoryDrawerContentView.largeTextThreshold + 1),
        ),
        actions: [],
      );

      expect(tester.widget<CSheet>(find.byType(CSheet)).scrollable, isFalse);
      expect(
        tester
            .widget<HistoryDrawerContentView>(
              find.byType(HistoryDrawerContentView),
            )
            .scrollable,
        isTrue,
      );
      // 首行始终可见
      expect(_moreButton, findsOneWidget);
      // 面板撑到高度上限，正文铺满首行以下的区域
      expect(
        tester.getRect(_panel).height,
        closeTo(_compactSize.height * CSheet.defaultMaxHeightRatio, 0.01),
      );
    });

    testWidgets('正文超高：首行固定不动，仅正文区域滚动', (tester) async {
      setViewSize(tester, _compactSize);
      await _pumpSheet(
        tester,
        testHistory(content: List.filled(80, 'line').join('\n')),
        actions: [],
        tags: const {
          1: {'work'},
        },
      );

      final tagTop = tester.getRect(find.text('#work')).top;
      final moreTop = tester.getRect(_moreButton).top;
      final maxPanelHeight = _compactSize.height * CSheet.defaultMaxHeightRatio;
      expect(tester.getRect(_panel).height, closeTo(maxPanelHeight, 0.01));

      await tester.drag(_bodyScroll, const Offset(0, -300));
      await tester.pumpAndSettle();

      // 滚动后首行位置不变，位移只发生在正文区域
      expect(tester.getRect(find.text('#work')).top, tagTop);
      expect(tester.getRect(_moreButton).top, moreTop);
      expect(_bodyPixels(tester), greaterThan(0));
    });
  });

    testWidgets('无来源点击来源入口打开来源选择弹窗', (tester) async {
      setViewSize(tester, _compactSize);
      await _pumpSheet(tester, testHistory(), actions: []);

      await tester.tap(find.widgetWithText(CButton, l10n.source));
      await tester.pumpAndSettle();
      expect(find.text(l10n.pickSource), findsOneWidget);
      await dialogManager.closeAll();
      await tester.pumpAndSettle();
    });

    testWidgets('有来源：来源图标还原为普通图标，清除入口只在更多菜单中展示', (tester) async {
      setViewSize(tester, _compactSize);
      const appInfo = AppInfo(id: 1, appId: 'app-1', devId: 'self', name: 'App One', iconB64: '');
      await _pumpSheet(
        tester,
        testHistory(source: 'app-1'),
        actions: [],
        sourceNotifier: () => _SourceNotifier(appInfo),
      );

      expect(find.byType(AppIcon), findsOneWidget);
      expect(find.widgetWithText(CButton, l10n.source), findsNothing);
      await _openMoreMenu(tester);
      expect(find.text(l10n.clearSource), findsOneWidget);
      expect(_menuLabels(tester), _textMenuWithSourceLabels);
      try {
        await tester.tap(find.text(l10n.clearSource));
        await tester.pumpAndSettle();
        expect(find.text(l10n.clearSourceConfirmText), findsOneWidget);
      } finally {
        await dialogManager.closeAll();
        await tester.pumpAndSettle();
      }
    });

  group('点击卡片', () {
    testWidgets('小屏：点击卡片以底部面板展示详情，点面板空白不关闭、点遮罩关闭', (tester) async {
      setViewSize(tester, _compactSize);
      await _pumpPage(tester);
      await tester.pumpAndSettle();

      await runPageTest(tester, () async {
        _tapFirstCard(tester);
        await tester.pumpAndSettle();

        expect(_sheet, findsOneWidget);
        expect(
          find.descendant(of: _sheet, matching: find.text('hello world')),
          findsOneWidget,
        );

        await _openMoreMenu(tester);
        expect(_menu, findsOneWidget);
        // 菜单遮罩拦截点击：只收起菜单，面板保留
        await tester.tapAt(const Offset(5, 5));
        await tester.pumpAndSettle();
        expect(_menu, findsNothing);
        expect(_sheet, findsOneWidget);

        await tester.tapAt(const Offset(5, 5));
        await tester.pumpAndSettle();
        expect(_sheet, findsNothing);
      });
    });

    testWidgets('小屏：面板内置顶后写库、通知列表并刷新菜单文案', (tester) async {
      setViewSize(tester, _compactSize);
      final fakes = await _pumpPage(tester, withDatabase: true);
      await tester.pumpAndSettle();

      await runPageTest(tester, () async {
        _tapFirstCard(tester);
        await tester.pumpAndSettle();
        await _openMoreMenu(tester);

        await tester.tap(find.text(l10n.topUp));
        await tester.pumpAndSettle();

        final container = ProviderScope.containerOf(tester.element(_sheet));
        final db = await container.read(appDbProvider.future);
        final record = await db.historyDao.getById(2);
        expect(record!.top, isTrue);
        // 列表收到更新增量，置顶操作记录已推送
        expect(fakes.histories.deltas, hasLength(1));
        expect(fakes.histories.deltas.single.isUpdate, isTrue);
        expect(fakes.histories.deltas.single.history.top, isTrue);
        expect(fakes.syncPush.pushed, hasLength(1));
        expect(fakes.syncPush.pushed.single.module, Module.historyTop);

        await _openMoreMenu(tester);
        expect(find.text(l10n.cancelTopUp), findsOneWidget);
        expect(find.text(l10n.topUp), findsNothing);
      });
    });

    testWidgets('小屏：修改内容收起面板并跳转修改内容页', (tester) async {
      setViewSize(tester, _compactSize);
      await _pumpPage(tester);
      await tester.pumpAndSettle();

      await runPageTest(tester, () async {
        _tapFirstCard(tester);
        await tester.pumpAndSettle();
        await _openMoreMenu(tester);

        await tester.tap(find.text(l10n.modifyContent));
        await tester.pumpAndSettle();

        expect(find.byType(ModifyContentPage), findsOneWidget);
        expect(_sheet, findsNothing);
        // 编辑框带入所选记录的内容
        expect(
          tester
              .widget<HistoryContentEditor>(find.byType(HistoryContentEditor))
              .controller
              .text,
          'hello world',
        );
      });
    });

    testWidgets('小屏：删除收起面板后弹出删除确认', (tester) async {
      setViewSize(tester, _compactSize);
      await _pumpPage(tester);
      await tester.pumpAndSettle();

      await runPageTest(tester, () async {
        _tapFirstCard(tester);
        await tester.pumpAndSettle();
        await _openMoreMenu(tester);

        await tester.tap(find.text(l10n.delete));
        await tester.pumpAndSettle();

        expect(_sheet, findsNothing);
        expect(
          find.text(l10n.clipListDeleteRecordDialogContent),
          findsOneWidget,
        );
        // 仅弹出确认，记录要确认后才删除
        expect(find.byType(CCard), findsNWidgets(2));
      });
    });

    testWidgets('大屏：点击卡片不弹底部面板', (tester) async {
      setViewSize(tester, _wideSize);
      await _pumpPage(tester);
      await tester.pumpAndSettle();

      await runPageTest(tester, () async {
        _tapFirstCard(tester);
        await tester.pumpAndSettle();

        expect(_sheet, findsNothing);
      });
    });
  });
}
