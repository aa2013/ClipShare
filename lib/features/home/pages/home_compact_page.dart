import 'dart:math';

import 'package:clipshare/core/services/history/missing_data_sync_progress_provider.dart';
import 'package:clipshare/features/history/providers/search_provider.dart';
import 'package:clipshare/features/home/providers/home_page_index_provider.dart';
import 'package:clipshare/features/home/providers/navigation_provider.dart';
import 'package:clipshare/l10n/l10n.dart';
import 'package:clipshare/routing/app_routes.dart';
import 'package:clipshare/shared/extensions/context_extension.dart';
import 'package:clipshare/shared/utils/consumer_wrapper.dart';
import 'package:clipshare/shared/widgets/base/loading_dots.dart';
import 'package:clipshare_ui/clipshare_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

/// 小屏首页壳：顶部节栏 + 页面内容 + 悬浮底部导航。
///
/// 底部导航叠在内容之上（原型口径），页面滚动内容自行留出底部安全间距；
/// 节栏与底部导航共用 [HomeNavigationItemData]，语言切换时随导航数据一起重建。
class HomeCompactPage extends ConsumerStatefulWidget {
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

  /// 顶部节栏：节图标 + 节名，历史节右侧追加补数进度与搜索入口。
  Widget _buildMobileBar(BuildContext context, int pageIndex) {
    final nav = widget.navItems[pageIndex];
    return CMobileBar(
      title: nav.resolvedCompactLabel,
      icon: Icon(nav.icon),
      showBrandLogo: false,
      trailing: _buildMobileBarTrailing(context, pageIndex),
    );
  }

  /// 节栏右侧操作区；仅历史节提供补数进度与搜索。
  Widget? _buildMobileBarTrailing(BuildContext context, int pageIndex) {
    if (pageIndex != historyPageIndex) {
      return null;
    }
    final sp = context.cSpacings;
    // 只订阅同步开关，进度数字由内部 Consumer 刷新，避免整页随每次进度跳动重建。
    final syncing = ref.watch(
      missingDataSyncProgressProvider.select((progress) => progress.syncing),
    );
    return Row(
      mainAxisSize: MainAxisSize.min,
      spacing: sp.sp2,
      children: [
        if (syncing) consumerWrapper(buildSyncingProgress),
        _buildSearchAction(),
      ],
    );
  }

  /// 历史节补数进度：各端聚合后的序号与总数。
  Widget buildSyncingProgress(BuildContext context, WidgetRef ref) {
    final progress = ref.watch(missingDataSyncProgressProvider);
    return LoadingDots(
      text: Text(
        '${l10n.homeAppBarSyncingProgressText}(${progress.sumSeq}/${progress.sumTotal})',
      ),
    );
  }

  /// 历史节搜索入口：存在关键词或详细条件时以选中态高亮。
  Widget _buildSearchAction() {
    final filter = ref.watch(searchProvider).filter;
    final searchActive = filter.content.isNotEmpty || filter.hasDetailCondition;
    return CIconButton(
      size: .md,
      selected: searchActive,
      tooltip: l10n.search,
      onPressed: () => context.pushNamed(AppRoutes.historySearch.name),
      icon: Icon(
        searchActive ? Icons.manage_search_rounded : Icons.search_rounded,
      ),
    );
  }

  /// 切换底部导航页序。
  void _onNavChanged(int value) {
    final indexNotifier = ref.read(homePageIndexProvider.notifier);
    indexNotifier.set(value);
  }
}
