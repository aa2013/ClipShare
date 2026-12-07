import 'dart:async';

import 'package:clipshare/core/services/device/device_provider.dart';
import 'package:clipshare/core/services/device/local_device_info.dart';
import 'package:clipshare/core/services/device/local_device_info_provider.dart';
import 'package:clipshare/core/services/history/missing_data_sync_progress_provider.dart';
import 'package:clipshare/core/services/transport/file/file_transfer_provider.dart';
import 'package:clipshare/core/services/transport/file/models/file_transfer_task.dart';
import 'package:clipshare/core/settings/quick_bar/quick_bar_config.dart';
import 'package:clipshare/core/settings/quick_bar/quick_bar_config_provider.dart';
import 'package:clipshare/core/settings/quick_bar/quick_bar_item_config.dart';
import 'package:clipshare/features/history/providers/search_provider.dart';
import 'package:clipshare/features/home/pages/home_wide_page.dart';
import 'package:clipshare/features/home/providers/home_page_index_provider.dart';
import 'package:clipshare/features/home/providers/navigation_provider.dart';
import 'package:clipshare/features/home/widgets/status_bar/wide_status_bar.dart';
import 'package:clipshare/l10n/l10n.dart';
import 'package:clipshare/shared/enums/history_content_type.dart';
import 'package:clipshare/shared/models/search_filter.dart';
import 'package:clipshare/shared/utils/toast.dart';
import 'package:clipshare_ui/clipshare_ui.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

/// 保持加载态，避免测试触发数据库。
class _FakeDeviceNotifier extends DeviceNotifier {
  @override
  Future<DeviceState> build() => Completer<DeviceState>().future;
}

/// 只记录筛选条件，避免触发数据库查询。
class _FakeSearchNotifier extends SearchNotifier {
  SearchFilter? lastFilter;

  @override
  SearchState build() => SearchState(filter: SearchFilter());

  @override
  void updateFilter(SearchFilter filter) {
    lastFilter = filter;
    state = state.copyWith(filter: filter);
  }
}

void main() {
  /// 按文案查找气泡提示，不依赖提示面板是否已显示。
  Finder findTooltip(String message) {
    return find.byWidgetPredicate(
      (widget) => widget is CTooltip && widget.message == message,
    );
  }

  Future<({ProviderContainer container, _FakeSearchNotifier search})> pumpPage(
    WidgetTester tester, {
    QuickBarConfig? quickBar,
  }) async {
    final search = _FakeSearchNotifier();
    final container = ProviderContainer(
      overrides: [
        homeNavigationItemsProvider.overrideWithValue(const [
          HomeNavigationItemData(icon: Icons.history, label: 'History'),
          HomeNavigationItemData(icon: Icons.settings, label: 'Settings'),
        ]),
        searchProvider.overrideWith(() => search),
        quickBarConfigProvider.overrideWith(
          (ref) async => quickBar ?? QuickBarConfig.defaults,
        ),
        deviceProvider.overrideWith(() => _FakeDeviceNotifier()),
        localDeviceInfoProvider.overrideWith(
          (ref) => Completer<LocalDeviceInfo>().future,
        ),
        fileTransferProvider.overrideWithValue(const <FileTransferTask>[]),
        missingDataSyncProgressProvider.overrideWithValue(
          const MissingDataSyncProgressState(),
        ),
      ],
    );
    addTearDown(container.dispose);
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(1280, 800);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          theme: CTheme.light(material: const CMaterialConfig(useBlur: false)),
          home: Stack(
            children: [
              const Scaffold(
                body: HomeWidePage(
                  pages: [SizedBox(), SizedBox()],
                ),
              ),
              CToastHost(controller: toastController),
            ],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    return (container: container, search: search);
  }

  testWidgets('快捷栏与底部入口按设计留出边距', (tester) async {
    await pumpPage(tester);
    expect(find.text('ClipShare'), findsOneWidget);
    expect(find.text(l10n.sidebarQuickAccess), findsOneWidget);
    for (final type in HistoryContentType.filterable) {
      expect(find.text(type.label), findsOneWidget);
    }
    expect(find.text('History'), findsNothing);
    expect(find.text('Settings'), findsOneWidget);
    expect(find.byIcon(Icons.lock_outline), findsOneWidget);
    expect(findTooltip(l10n.sidebarQuickAccessManage), findsOneWidget);
    expect(findTooltip(l10n.sidebarQrConnect), findsOneWidget);
    expect(find.byType(CDeviceTag), findsOneWidget);
    expect(tester.getTopLeft(find.byType(WideStatusBar)), const Offset(240, 768));
    expect(tester.getTopLeft(find.byType(CDeviceTag)).dx, 260);

    expect(tester.getTopLeft(find.text('ClipShare')).dx, 52);
    expect(tester.getTopLeft(findTooltip(l10n.fold)).dy, 12);
    expect(tester.getTopLeft(find.text(l10n.sidebarQuickAccess)).dx, 40);
    expect(tester.getTopLeft(find.byIcon(Icons.settings)).dx, 16);
  });

  testWidgets('选择类型切回历史页并应用筛选，底部入口切换页面', (tester) async {
    final page = await pumpPage(tester);

    await tester.tap(find.text('Text'));
    await tester.pumpAndSettle();
    expect(page.search.lastFilter?.type, HistoryContentType.text);
    expect(page.container.read(homePageIndexProvider), 0);

    await tester.tap(find.text('Settings'));
    await tester.pumpAndSettle();
    expect(page.container.read(homePageIndexProvider), 1);
  });

  testWidgets('侧栏折叠与展开保持目标宽度', (tester) async {
    await pumpPage(tester);
    expect(tester.getSize(find.byType(CSidebar)).width, 240);

    await tester.tap(findTooltip(l10n.fold));
    await tester.pumpAndSettle();
    expect(tester.getSize(find.byType(CSidebar)).width, 64);

    await tester.tap(find.byIcon(Icons.menu));
    await tester.pumpAndSettle();
    expect(tester.getSize(find.byType(CSidebar)).width, 240);
  });

  testWidgets('标签快捷项写入标签筛选，「全部」清除类型与标签', (tester) async {
    final page = await pumpPage(
      tester,
      quickBar: const QuickBarConfig(items: [
        QuickBarItemConfig.all(),
        QuickBarItemConfig.forType(HistoryContentType.text),
        QuickBarItemConfig.forTag('work'),
      ]),
    );
    expect(find.text('#work'), findsOneWidget);
    expect(find.text('Image'), findsNothing);

    await tester.tap(find.text('#work'));
    await tester.pumpAndSettle();
    expect(page.search.lastFilter?.tags, {'work'});
    expect(page.container.read(homePageIndexProvider), 0);

    await tester.tap(find.text(l10n.allHistoryContentType));
    await tester.pumpAndSettle();
    expect(page.search.lastFilter?.type, HistoryContentType.all);
    expect(page.search.lastFilter?.tags, isEmpty);
  });

  testWidgets('侧栏折叠后快捷项跟随配置', (tester) async {
    await pumpPage(
      tester,
      quickBar: const QuickBarConfig(items: [
        QuickBarItemConfig.all(),
        QuickBarItemConfig.forTag('work'),
      ]),
    );
    await tester.tap(findTooltip(l10n.fold));
    await tester.pumpAndSettle();
    expect(findTooltip('#work'), findsOneWidget);
  });

  testWidgets('点击管理快捷栏打开管理弹窗', (tester) async {
    await pumpPage(tester);
    await tester.tap(findTooltip(l10n.sidebarQuickAccessManage));
    await tester.pumpAndSettle();
    expect(find.text(l10n.sidebarQuickAccessManage), findsOneWidget);
    expect(find.text(l10n.sidebarQuickAccessAdd), findsOneWidget);
  });
}
