import 'package:clipshare/core/database/tables/device.dart';
import 'package:clipshare/core/services/device/device_provider.dart';
import 'package:clipshare/core/services/device/device_registry.dart';
import 'package:clipshare/core/services/history/missing_data_sync_progress_provider.dart';
import 'package:clipshare/core/settings/quick_bar/quick_bar_config.dart';
import 'package:clipshare/core/settings/quick_bar/quick_bar_config_provider.dart';
import 'package:clipshare/features/history/models/history_locator_state.dart';
import 'package:clipshare/features/history/pages/history_search_page.dart';
import 'package:clipshare/features/history/providers/history_locator_provider.dart';
import 'package:clipshare/features/history/providers/search_provider.dart';
import 'package:clipshare/features/history/widgets/search/history_search_bar.dart';
import 'package:clipshare/features/home/pages/home_compact_page.dart';
import 'package:clipshare/features/home/providers/home_page_index_provider.dart';
import 'package:clipshare/features/home/providers/navigation_provider.dart';
import 'package:clipshare/features/home/widgets/compact/compact_sync_chip.dart';
import 'package:clipshare/features/home/widgets/compact/compact_sync_sheet.dart';
import 'package:clipshare/features/home/widgets/sidebar/quick_bar_manage_dialog.dart';
import 'package:clipshare/l10n/gen/app_localizations_en.dart';
import 'package:clipshare/l10n/l10n_global.dart';
import 'package:clipshare/routing/app_routes.dart';
import 'package:clipshare/shared/models/history/search_filter.dart';
import 'package:clipshare/shared/utils/dialog.dart';
import 'package:clipshare/shared/widgets/app_bar_back_button.dart';
import 'package:clipshare_ui/clipshare_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nativeapi_flutter/nativeapi_flutter.dart' show WindowId;

import '../../helpers/search_notifier_fakes.dart';

/// 固定生效关键词的搜索态，用于验证入口圆点与关键词回填。
class _ActiveFakeSearchNotifier extends SearchNotifier {
  @override
  SearchState build(WindowId? windowId) => SearchState(filter: SearchFilter(content: 'active'));
}

/// 固定处于定位态的定位状态源，并记录外壳返回请求次数。
class _FakeLocatorNotifier extends HistoryLocatorNotifier {
  var exitRequests = 0;

  @override
  HistoryLocatorState build(WindowId? windowId) {
    return const HistoryLocatorState(active: true, presented: true);
  }

  @override
  void requestExit() {
    exitRequests++;
  }
}

/// 固定补数进度：跳过消息同步与设备生命周期事件订阅。
class _FakeSyncProgress extends MissingDataSyncProgress {
  @override
  MissingDataSyncProgressState build() => const MissingDataSyncProgressState();
}

/// 带进行中补数的固定进度。
class _SyncingFakeSyncProgress extends MissingDataSyncProgress {
  @override
  MissingDataSyncProgressState build() => const MissingDataSyncProgressState(
    entries: {
      'device-a': MissingDataSyncProgressEntry(seq: 1, total: 3),
    },
  );
}

/// 全部设备已完成、处于完成态保持期的固定进度。
class _CompletedFakeSyncProgress extends MissingDataSyncProgress {
  @override
  MissingDataSyncProgressState build() => const MissingDataSyncProgressState(
    entries: {
      'device-a': MissingDataSyncProgressEntry(seq: 3, total: 3),
    },
    completed: true,
  );
}

/// 固定包含一台已配对设备的设备状态源，供同步进度面板关联设备信息。
class _SyncDeviceNotifier extends DeviceNotifier {
  @override
  Future<DeviceState> build() async {
    return DeviceState(
      storedDevices: {
        'device-a': emptyDevice(
          guid: 'device-a',
          devName: 'Phone',
          type: 'Android',
          isPaired: true,
        ),
      },
      discoveryDevices: const {},
      registry: DeviceRegistry(),
      self: emptyDevice(
        guid: 'self',
        devName: 'Self',
        type: 'Windows',
        isPaired: true,
      ),
      selfId: 'self',
    );
  }
}

const _navItems = [
  HomeNavigationItemData(icon: Icons.history, label: 'Records', compactLabel: 'History'),
  HomeNavigationItemData(icon: Icons.devices_rounded, label: 'My Devices', compactLabel: 'Devices'),
  HomeNavigationItemData(icon: Icons.sync_alt_outlined, label: 'File Transfer', compactLabel: 'Transfer'),
  HomeNavigationItemData(icon: Icons.settings, label: 'App Settings', compactLabel: 'Settings'),
];

const _pages = [
  Text('page-history'),
  Text('page-devices'),
  Text('page-transfer'),
  Text('page-settings'),
];

void main() {
  setUp(() {
    l10n = AppLocalizationsEn();
  });

  /// 首页壳与独立搜索页走同一张路由表，搜索入口经由命名路由压栈。
  Widget buildApp(ProviderContainer container) {
    final router = GoRouter(
      initialLocation: AppRoutes.home.path,
      routes: [
        GoRoute(
          path: AppRoutes.home.path,
          builder: (context, state) => const SizedBox(
            width: 384,
            height: 679,
            child: HomeCompactPage(pages: _pages, navItems: _navItems),
          ),
        ),
        GoRoute(
          path: AppRoutes.historySearch.path,
          name: AppRoutes.historySearch.name,
          builder: (context, state) => const HistorySearchPage(),
        ),
      ],
    );
    addTearDown(router.dispose);
    return UncontrolledProviderScope(
      container: container,
      child: MaterialApp.router(
        theme: CTheme.light(material: const CMaterialConfig(useBlur: false)),
        routerConfig: router,
      ),
    );
  }

  ProviderContainer buildContainer() {
    return ProviderContainer(overrides: [
      searchProvider(null).overrideWith(FakeSearchNotifier.new),
      missingDataSyncProgressProvider.overrideWith(_FakeSyncProgress.new),
      quickBarConfigProvider.overrideWith((ref) async => QuickBarConfig.defaults),
    ]);
  }

  testWidgets('节栏与底部导航共用导航数据，点击条目切换页序', (tester) async {
    final container = buildContainer();
    addTearDown(container.dispose);
    await tester.pumpWidget(buildApp(container));

    // 节栏：当前节短文案 + 节图标
    final bar = find.byType(CAppBar);
    expect(find.descendant(of: bar, matching: find.text('History')), findsOneWidget);
    expect(find.descendant(of: bar, matching: find.byIcon(Icons.history)), findsOneWidget);

    // 底部导航：全部条目均在，且使用短文案避免截断
    final nav = find.byType(CBottomNav);
    expect(nav, findsOneWidget);
    for (final item in _navItems) {
      expect(find.descendant(of: nav, matching: find.text(item.resolvedCompactLabel)), findsOneWidget);
      expect(find.descendant(of: nav, matching: find.text(item.label)), findsNothing);
    }

    // 悬浮叠层：内容区一直延伸到导航背后，而不是在导航上方结束
    final navRect = tester.getRect(nav);
    final contentRect = tester.getRect(find.byType(IndexedStack));
    expect(contentRect.bottom, greaterThan(navRect.top));

    // 切换到设备节：页序、节栏标题与搜索入口同步变化
    await tester.tap(find.descendant(of: nav, matching: find.text('Devices')));
    await tester.pumpAndSettle();
    expect(container.read(homePageIndexProvider), 1);
    expect(find.descendant(of: bar, matching: find.text('Devices')), findsOneWidget);
    expect(find.descendant(of: bar, matching: find.byIcon(Icons.search_rounded)), findsNothing);
    expect(find.descendant(of: bar, matching: find.byIcon(Icons.tune)), findsNothing);
    expect(find.descendant(of: bar, matching: find.byIcon(Icons.devices_rounded)), findsOneWidget);
  });

  testWidgets('历史节挂搜索入口，补数进行中在节栏展示聚合进度', (tester) async {
    final container = ProviderContainer(overrides: [
      searchProvider(null).overrideWith(FakeSearchNotifier.new),
      missingDataSyncProgressProvider.overrideWith(_SyncingFakeSyncProgress.new),
      quickBarConfigProvider.overrideWith((ref) async => QuickBarConfig.defaults),
    ]);
    addTearDown(container.dispose);
    await tester.pumpWidget(buildApp(container));

    final bar = find.byType(CAppBar);
    expect(find.descendant(of: bar, matching: find.byIcon(Icons.search_rounded)), findsOneWidget);
    expect(find.descendant(of: bar, matching: find.byType(CSyncChip)), findsOneWidget);
    expect(find.descendant(of: bar, matching: find.text('1/3')), findsOneWidget);
    // 节名不被进度替换
    expect(find.descendant(of: bar, matching: find.text('History')), findsOneWidget);
  });

  testWidgets('其他节同样在节栏展示补数进度', (tester) async {
    final container = ProviderContainer(overrides: [
      searchProvider(null).overrideWith(FakeSearchNotifier.new),
      missingDataSyncProgressProvider.overrideWith(_SyncingFakeSyncProgress.new),
      quickBarConfigProvider.overrideWith((ref) async => QuickBarConfig.defaults),
    ]);
    addTearDown(container.dispose);
    await tester.pumpWidget(buildApp(container));

    final nav = find.byType(CBottomNav);
    await tester.tap(find.descendant(of: nav, matching: find.text('Devices')));
    await tester.pumpAndSettle();

    final bar = find.byType(CAppBar);
    expect(find.descendant(of: bar, matching: find.byType(CSyncChip)), findsOneWidget);
    expect(find.descendant(of: bar, matching: find.text('1/3')), findsOneWidget);
    expect(find.descendant(of: bar, matching: find.byIcon(Icons.search_rounded)), findsNothing);
  });

  testWidgets('点击同步进度 pill 打开各设备同步进度面板', (tester) async {
    final container = ProviderContainer(overrides: [
      searchProvider(null).overrideWith(FakeSearchNotifier.new),
      missingDataSyncProgressProvider.overrideWith(_SyncingFakeSyncProgress.new),
      quickBarConfigProvider.overrideWith((ref) async => QuickBarConfig.defaults),
      deviceProvider.overrideWith(_SyncDeviceNotifier.new),
    ]);
    addTearDown(container.dispose);
    await tester.pumpWidget(buildApp(container));
    try {
      await tester.tap(find.byType(CSyncChip));
      await tester.pumpAndSettle();

      final sheet = find.byType(CompactSyncProgressSheet);
      expect(sheet, findsOneWidget);
      expect(find.descendant(of: sheet, matching: find.text(l10n.syncDeviceProgress)), findsOneWidget);
      expect(find.descendant(of: sheet, matching: find.text('Phone')), findsOneWidget);
      expect(find.descendant(of: sheet, matching: find.text('1/3')), findsOneWidget);
    } finally {
      await dialogManager.closeAll();
      await tester.pumpAndSettle();
    }
  });

  testWidgets('补数完成态停留片刻后隐藏同步 pill', (tester) async {
    final container = ProviderContainer(overrides: [
      searchProvider(null).overrideWith(FakeSearchNotifier.new),
      missingDataSyncProgressProvider.overrideWith(_CompletedFakeSyncProgress.new),
      quickBarConfigProvider.overrideWith((ref) async => QuickBarConfig.defaults),
    ]);
    addTearDown(container.dispose);
    await tester.pumpWidget(buildApp(container));

    expect(find.byType(CSyncChip), findsOneWidget);
    expect(find.byIcon(Icons.check_circle_outline), findsOneWidget);

    await tester.pump(CompactSyncChip.doneHoldDuration);
    await tester.pumpAndSettle();
    expect(find.byType(CSyncChip), findsNothing);
  });

  testWidgets('搜索入口压入独立搜索页，返回后回到历史节', (tester) async {
    final container = ProviderContainer(overrides: [
      searchProvider(null).overrideWith(RecordingSearchNotifier.new),
      missingDataSyncProgressProvider.overrideWith(_FakeSyncProgress.new),
    ]);
    addTearDown(container.dispose);
    await tester.pumpWidget(buildApp(container));

    await tester.tap(find.byIcon(Icons.search_rounded));
    await tester.pumpAndSettle();
    expect(find.byType(HistorySearchPage), findsOneWidget);
    expect(find.byType(HistorySearchBar), findsOneWidget);
    // 独立路由页整屏覆盖首页壳，搜索态不再显示悬浮底部导航。
    expect(find.byType(CBottomNav), findsNothing);

    // 返回按钮的图标随平台规格变化，关闭行为保持一致。
    await tester.tap(find.byType(AppBarBackButton));
    await tester.pumpAndSettle();
    expect(find.byType(HistorySearchPage), findsNothing);
    expect(find.byType(HistorySearchBar), findsNothing);
    expect(find.byType(CAppBar), findsOneWidget);
    expect(find.byType(CBottomNav), findsOneWidget);
  });

  testWidgets('存在生效条件时搜索入口点亮圆点，进入搜索回填关键词', (tester) async {
    final container = ProviderContainer(overrides: [
      searchProvider(null).overrideWith(_ActiveFakeSearchNotifier.new),
      missingDataSyncProgressProvider.overrideWith(_FakeSyncProgress.new),
    ]);
    addTearDown(container.dispose);
    await tester.pumpWidget(buildApp(container));

    expect(find.byKey(HomeCompactPage.searchActiveDotKey), findsOneWidget);

    await tester.tap(find.byIcon(Icons.search_rounded));
    await tester.pumpAndSettle();
    // 搜索行接管后圆点随入口一起让位，关键词回填到输入框
    expect(find.byKey(HomeCompactPage.searchActiveDotKey), findsNothing);
    final field = tester.widget<EditableText>(find.byType(EditableText));
    expect(field.controller.text, 'active');
  });

  testWidgets('历史节搜索旁挂快捷栏管理入口，点击打开管理弹窗', (tester) async {
    final container = buildContainer();
    addTearDown(container.dispose);
    await tester.pumpWidget(buildApp(container));

    final bar = find.byType(CAppBar);
    final manageButton = find.descendant(
      of: bar,
      matching: find.byIcon(Icons.tune),
    );
    expect(manageButton, findsOneWidget);

    // 入口与搜索按钮并排，位于搜索左侧。
    final manageRect = tester.getRect(manageButton);
    final searchRect = tester.getRect(
      find.descendant(of: bar, matching: find.byIcon(Icons.search_rounded)),
    );
    expect(manageRect.right, lessThan(searchRect.left));

    await tester.tap(manageButton);
    await tester.pumpAndSettle();
    expect(find.byType(QuickBarManageDialog), findsOneWidget);
    expect(find.text(l10n.sidebarQuickAccessManage), findsOneWidget);

    // 关闭弹窗，避免残留控制器影响后续用例。
    await tester.tap(find.text(l10n.dialogCancelText));
    await tester.pumpAndSettle();
    expect(find.byType(QuickBarManageDialog), findsNothing);
  });

  testWidgets('定位态历史节 AppBar 展示标题，切换节保持定位态，返回请求退出', (tester) async {
    final locator = _FakeLocatorNotifier();
    final container = ProviderContainer(overrides: [
      searchProvider(null).overrideWith(FakeSearchNotifier.new),
      missingDataSyncProgressProvider.overrideWith(_FakeSyncProgress.new),
      quickBarConfigProvider.overrideWith(
        (ref) async => QuickBarConfig.defaults,
      ),
      historyLocatorProvider(null).overrideWith(() => locator),
    ]);
    addTearDown(container.dispose);
    await tester.pumpWidget(buildApp(container));
    await tester.pumpAndSettle();

    final bar = find.byType(CAppBar);
    expect(
      find.descendant(of: bar, matching: find.text(l10n.historyLocateTitle)),
      findsOneWidget,
    );
    expect(
      find.descendant(of: bar, matching: find.byType(AppBarBackButton)),
      findsOneWidget,
    );
    expect(
      find.descendant(of: bar, matching: find.byIcon(Icons.search_rounded)),
      findsNothing,
    );

    final nav = find.byType(CBottomNav);
    await tester.tap(find.descendant(of: nav, matching: find.text('Devices')));
    await tester.pump();
    expect(
      find.descendant(of: bar, matching: find.text('Devices')),
      findsOneWidget,
    );
    expect(locator.exitRequests, 0);

    await tester.tap(find.descendant(of: nav, matching: find.text('History')));
    await tester.pumpAndSettle();
    expect(
      find.descendant(of: bar, matching: find.text(l10n.historyLocateTitle)),
      findsOneWidget,
    );
    expect(locator.exitRequests, 0);

    await tester.tap(
      find.descendant(of: bar, matching: find.byType(AppBarBackButton)),
    );
    await tester.pump();
    expect(locator.exitRequests, 1);
  });
}
