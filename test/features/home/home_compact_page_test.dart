import 'package:clipshare/core/services/history/missing_data_sync_progress_provider.dart';
import 'package:clipshare/features/history/providers/search_provider.dart';
import 'package:clipshare/features/home/pages/home_compact_page.dart';
import 'package:clipshare/features/home/providers/home_page_index_provider.dart';
import 'package:clipshare/features/home/providers/navigation_provider.dart';
import 'package:clipshare/l10n/gen/app_localizations_en.dart';
import 'package:clipshare/l10n/l10n_global.dart';
import 'package:clipshare/shared/models/search_filter.dart';
import 'package:clipshare_ui/clipshare_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

/// 固定空搜索态：跳过真实 Notifier 对设备/标签/来源的异步依赖。
class _FakeSearchNotifier extends SearchNotifier {
  @override
  SearchState build() => SearchState(filter: SearchFilter());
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

  Widget buildApp(ProviderContainer container) {
    return UncontrolledProviderScope(
      container: container,
      child: MaterialApp(
        theme: CTheme.light(material: const CMaterialConfig(useBlur: false)),
        home: const SizedBox(
          width: 384,
          height: 679,
          child: HomeCompactPage(pages: _pages, navItems: _navItems),
        ),
      ),
    );
  }

  ProviderContainer buildContainer() {
    return ProviderContainer(overrides: [
      searchProvider.overrideWith(_FakeSearchNotifier.new),
      missingDataSyncProgressProvider.overrideWith(_FakeSyncProgress.new),
    ]);
  }

  testWidgets('节栏与底部导航共用导航数据，点击条目切换页序', (tester) async {
    final container = buildContainer();
    addTearDown(container.dispose);
    await tester.pumpWidget(buildApp(container));

    // 节栏：当前节短文案 + 节图标
    final bar = find.byType(CMobileBar);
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
    expect(find.descendant(of: bar, matching: find.byIcon(Icons.devices_rounded)), findsOneWidget);
  });

  testWidgets('历史节挂搜索入口，补数进行中在节栏展示聚合进度', (tester) async {
    final container = ProviderContainer(overrides: [
      searchProvider.overrideWith(_FakeSearchNotifier.new),
      missingDataSyncProgressProvider.overrideWith(_SyncingFakeSyncProgress.new),
    ]);
    addTearDown(container.dispose);
    await tester.pumpWidget(buildApp(container));

    final bar = find.byType(CMobileBar);
    expect(find.descendant(of: bar, matching: find.byIcon(Icons.search_rounded)), findsOneWidget);
    expect(find.descendant(of: bar, matching: find.text('Syncing(1/3)')), findsOneWidget);
    // 节名不被进度替换
    expect(find.descendant(of: bar, matching: find.text('History')), findsOneWidget);
  });
}
