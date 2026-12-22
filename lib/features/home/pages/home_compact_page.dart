import 'dart:async';
import 'dart:math';

import 'package:clipshare/core/settings/quick_bar/quick_bar_config.dart';
import 'package:clipshare/core/settings/quick_bar/quick_bar_config_provider.dart';
import 'package:clipshare/features/history/providers/history_locator_provider.dart';
import 'package:clipshare/features/history/providers/search_provider.dart';
import 'package:clipshare/features/home/providers/home_page_index_provider.dart';
import 'package:clipshare/features/home/providers/navigation_provider.dart';
import 'package:clipshare/features/home/widgets/compact/compact_sync_chip.dart';
import 'package:clipshare/features/home/widgets/compact/compact_sync_sheet.dart';
import 'package:clipshare/features/home/widgets/sidebar/quick_bar_manage_dialog.dart';
import 'package:clipshare/l10n/l10n.dart';
import 'package:clipshare/routing/app_routes.dart';
import 'package:clipshare/shared/extensions/context_extension.dart';
import 'package:clipshare/shared/utils/dialog.dart';
import 'package:clipshare/shared/widgets/app_bar_back_button.dart';
import 'package:clipshare_ui/clipshare_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

/// 小屏首页壳：顶部节栏 + 页面内容 + 悬浮底部导航。
///
/// 底部导航叠在内容之上（原型口径），页面滚动内容自行留出底部安全间距；
/// 节栏与底部导航共用 [HomeNavigationItemData]，语言切换时随导航数据一起重建。
class HomeCompactPage extends ConsumerStatefulWidget {
  /// 生效搜索条件圆点的 key，供测试定位。
  static const searchActiveDotKey = Key('history-search-active-dot');

  /// 页面列表，顺序与 [navItems] 一一对应。
  final List<Widget> pages;

  /// 已过滤小屏不展示项的导航数据，顺序与 [pages] 一致。
  final List<HomeNavigationItemData> navItems;

  const HomeCompactPage({
    super.key,
    required this.pages,
    required this.navItems,
  });

  @override
  ConsumerState<ConsumerStatefulWidget> createState() => _HomeCompactPageState();
}

class _HomeCompactPageState extends ConsumerState<HomeCompactPage> {
  /// 紧凑模式首个页面固定为历史页
  static const historyPageIndex = 0;

  /// 生效搜索条件标记：入口右上角品牌色圆点的尺寸与内缩。
  static const searchActiveDotSize = 6.0;
  static const searchActiveDotInset = 3.0;

  /// 底部导航条目：图标与节栏共用导航数据里的图标，文案用短标签避免截断
  List<CBottomNavItem> get _bottomNavItems => [
    for (final item in widget.navItems)
      CBottomNavItem(
        icon: Icon(item.icon),
        label: item.resolvedCompactLabel,
      ),
  ];

  @override
  Widget build(BuildContext context) {
    final sp = context.cSpacings;
    final pageIndex = min(ref.watch(homePageIndexProvider), widget.pages.length - 1);
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: SafeArea(
        // 底部安全区由悬浮导航自身承接，内容区占满到窗口底边
        bottom: false,
        child: Stack(
          children: [
            Column(
              children: [
                _buildMobileBar(context, pageIndex),
                Expanded(
                  child: IndexedStack(
                    index: pageIndex,
                    children: [
                      for (var i = 0; i < widget.pages.length; i++)
                        TickerMode(
                          enabled: i == pageIndex,
                          child: widget.pages[i],
                        ),
                    ],
                  ),
                ),
              ],
            ),
            Positioned(
              left: sp.sp4,
              right: sp.sp4,
              bottom: sp.sp4 + context.media.padding.bottom,
              child: CBottomNav(
                items: _bottomNavItems,
                selectedIndex: pageIndex,
                onChanged: _onNavChanged,
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// 顶部节栏：节图标 + 节名；右侧展示补数进度，历史节追加管理入口与搜索入口。
  Widget _buildMobileBar(BuildContext context, int pageIndex) {
    final windowId = context.popupWindowId;
    final locator = ref.watch(historyLocatorProvider(windowId));
    if (pageIndex == historyPageIndex && locator.presented) {
      final locatorNotifier = ref.read(historyLocatorProvider(windowId).notifier);
      return CAppBar(
        primary: false,
        title: l10n.historyLocateTitle,
        showBrandLogo: false,
        leading: AppBarBackButton(onPressed: locatorNotifier.requestExit),
      );
    }
    final nav = widget.navItems[pageIndex];
    // 外层 SafeArea 已消费顶部安全区，栏自身不再重复处理。
    return CAppBar(
      primary: false,
      title: nav.resolvedCompactLabel,
      icon: Icon(nav.icon),
      showBrandLogo: false,
      trailing: _buildMobileBarTrailing(context, pageIndex),
    );
  }

  /// 节栏右侧操作区：所有节都提供补数进度 pill，历史节追加快捷栏管理与搜索。
  Widget _buildMobileBarTrailing(BuildContext context, int pageIndex) {
    final sp = context.cSpacings;
    final actions = <Widget>[
      CompactSyncChip(onTap: _openSyncProgressSheet),
    ];
    if (pageIndex == historyPageIndex) {
      actions.add(_buildQuickBarManageAction());
      actions.add(_buildSearchAction());
    }
    return Row(
      mainAxisSize: MainAxisSize.min,
      spacing: sp.sp2,
      children: actions,
    );
  }

  /// 打开各设备同步进度底部面板。
  void _openSyncProgressSheet() {
    dialogManager.sheet(
      context,
      builder: (context, open, onClose) => CompactSyncProgressSheet(
        open: open,
        onClose: onClose,
      ),
    );
  }

  /// 历史节快捷栏管理入口：与宽屏侧栏共用同一配置与管理弹窗。
  Widget _buildQuickBarManageAction() {
    return CIconButton(
      size: .sm,
      tooltip: l10n.sidebarQuickAccessManage,
      onPressed: _openQuickBarManage,
      icon: const Icon(Icons.tune),
    );
  }

  /// 打开管理弹窗；条目确认后写库并等待配置重建，小屏类别快捷区随之刷新。
  void _openQuickBarManage() {
    final quickBar = ref.read(quickBarConfigProvider).value ?? QuickBarConfig.defaults;
    showQuickBarManageDialog(
      context,
      items: quickBar.items,
      onSave: (items) => saveQuickBarItems(ref, items),
    );
  }

  /// 历史节搜索入口：存在关键词或详细条件时在右上角点亮品牌色圆点。
  Widget _buildSearchAction() {
    final windowId = context.popupWindowId;
    final filter = ref.watch(searchProvider(windowId)).filter;
    final searchActive = filter.content.isNotEmpty || filter.hasDetailCondition;
    final button = CIconButton(
      size: .sm,
      tooltip: l10n.search,
      onPressed: _openSearch,
      icon: const Icon(Icons.search_rounded),
    );
    if (!searchActive) {
      return button;
    }
    final dotColor = context.appColors.brandFill;
    return Stack(
      clipBehavior: Clip.none,
      children: [
        button,
        Positioned(
          top: searchActiveDotInset,
          right: searchActiveDotInset,
          child: Container(
            key: HomeCompactPage.searchActiveDotKey,
            width: searchActiveDotSize,
            height: searchActiveDotSize,
            decoration: BoxDecoration(
              color: dotColor,
              shape: BoxShape.circle,
            ),
          ),
        ),
      ],
    );
  }

  /// 打开独立搜索页；草稿由搜索页进入时按当前生效条件回填。
  void _openSearch() {
    unawaited(context.pushNamed(AppRoutes.historySearch.name));
  }

  /// 切换底部导航页序。
  void _onNavChanged(int value) {
    final indexNotifier = ref.read(homePageIndexProvider.notifier);
    indexNotifier.set(value);
  }
}
