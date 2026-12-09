import 'package:clipshare/core/constants/app_constants.dart';
import 'package:clipshare/core/database/app_database_provider.dart';
import 'package:clipshare/core/settings/quick_bar/quick_bar_config.dart';
import 'package:clipshare/core/settings/quick_bar/quick_bar_config_provider.dart';
import 'package:clipshare/core/settings/quick_bar/quick_bar_item_config.dart';
import 'package:clipshare/features/device/widgets/network_address_dialog.dart';
import 'package:clipshare/features/history/providers/search_provider.dart';
import 'package:clipshare/features/home/providers/drawer_provider.dart';
import 'package:clipshare/features/home/providers/home_page_index_provider.dart';
import 'package:clipshare/features/home/providers/navigation_provider.dart';
import 'package:clipshare/features/home/utils/quick_bar_visuals.dart';
import 'package:clipshare/features/home/widgets/sidebar/quick_bar_manage_dialog.dart';
import 'package:clipshare/features/home/widgets/sidebar/wide_sidebar_footer_item.dart';
import 'package:clipshare/features/home/widgets/sidebar/wide_sidebar_rail_button.dart';
import 'package:clipshare/features/home/widgets/sidebar/wide_sidebar_swatch.dart';
import 'package:clipshare/features/home/widgets/status_bar/wide_status_bar_host.dart';
import 'package:clipshare/features/settings/pages/settings_tablet.dart';
import 'package:clipshare/l10n/l10n.dart';
import 'package:clipshare/shared/constants/assets.dart';
import 'package:clipshare/shared/extensions/time_extension.dart';
import 'package:clipshare/shared/models/search_filter.dart';
import 'package:clipshare/shared/utils/consumer_wrapper.dart';
import 'package:clipshare/shared/utils/dialog.dart';
import 'package:clipshare/shared/widgets/base/multi_drawer.dart';
import 'package:clipshare_ui/clipshare_ui.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class HomeWidePage extends ConsumerStatefulWidget {
  /// 顺序需与首页导航项一致。
  final List<Widget> pages;

  const HomeWidePage({
    super.key,
    required this.pages,
  });

  @override
  ConsumerState<HomeWidePage> createState() => _HomeWidePageState();
}

class _HomeWidePageState extends ConsumerState<HomeWidePage> {
  static const historyPageIndex = 0;

  static const itemGap = 2.0;

  /// 设置弹窗尺寸
  static const settingsDialogSize = Size(720, 520);

  var extended = true;

  var quickOpen = true;

  int get index => ref.watch(homePageIndexProvider);

  @override
  Widget build(BuildContext context) {
    final navItems = ref.watch(homeNavigationItemsProvider);
    // 整页必须构成可命中区域：本页外层没有 Scaffold/Material，未被控件吸收的
    // 点击会穿透到路由自带的 ModalBarrier，非可关闭路由会播放系统提示音。
    // 用不参与手势竞技场的 Listener 承接，不影响页内控件的点击与拖拽。
    return Listener(
      behavior: HitTestBehavior.opaque,
      child: Stack(
        children: [
          Row(
            children: [
              _buildSidebar(context, navItems),
              Expanded(
                child: Column(
                  children: [
                    Expanded(
                      child: IndexedStack(
                        index: index,
                        children: [
                          for (var i = 0; i < widget.pages.length; i++)
                            TickerMode(
                              enabled: i == index,
                              child: widget.pages[i],
                            ),
                        ],
                      ),
                    ),
                    const WideStatusBarHost(),
                  ],
                ),
              ),
            ],
          ),
          consumerWrapper(_buildDrawer),
        ],
      ),
    );
  }

  Widget _buildSidebar(
    BuildContext context,
    List<HomeNavigationItemData> navItems,
  ) {
    final sp = context.cSpacings;
    final collapsed = !extended;
    return CSidebar(
      collapsed: collapsed,
      // 快捷栏标题固定、条目区内部滚动，中段不再整体滚动。
      bodyScrollable: false,
      padding: EdgeInsets.fromLTRB(sp.sp2, sp.sp3, sp.sp2, sp.sp2),
      brand: Padding(
        padding: EdgeInsets.only(bottom: sp.sp3),
        child: _buildBrand(context, collapsed),
      ),
      body: _buildQuickBar(context, collapsed),
      footer: Padding(
        padding: EdgeInsets.only(top: sp.sp3),
        child: _buildFooter(context, collapsed, navItems),
      ),
    );
  }

  Widget _buildBrand(BuildContext context, bool collapsed) {
    final colors = context.appColors;
    final sp = context.cSpacings;
    if (collapsed) {
      return Center(
        child: CTooltip(
          message: l10n.unfold,
          placement: CTooltipPlacement.right,
          child: WideSidebarRailButton(
            selected: false,
            onTap: () => setState(() => extended = true),
            child: const Icon(Icons.menu),
          ),
        ),
      );
    }
    return Padding(
      padding: EdgeInsets.only(left: sp.sp2, right: sp.sp1),
      child: Row(
        children: [
          Image.asset(
            logoPngPath,
            width: 28,
            height: 28,
          ),
          SizedBox(width: sp.sp2),
          Flexible(
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text(
                appName,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: colors.ink,
                ),
              ),
            ),
          ),
          CIconButton(
            size: .md,
            icon: const Icon(Icons.qr_code_2),
            tooltip: l10n.sidebarQrConnect,
            onPressed: () => showNetworkAddressDialog(context),
          ),
          SizedBox(width: sp.sp2),
          CIconButton(
            size: .md,
            icon: const Icon(Icons.chevron_left),
            tooltip: l10n.fold,
            onPressed: () => setState(() => extended = false),
          ),
        ],
      ),
    );
  }

  Widget _buildQuickBar(BuildContext context, bool collapsed) {
    final sp = context.cSpacings;
    final filter = ref.watch(searchProvider.select((state) => state.filter));
    final quickBar = ref.watch(quickBarConfigProvider).value ?? QuickBarConfig.defaults;
    final items = quickBar.normalizedItems();
    final onHistoryPage = index == historyPageIndex;
    if (collapsed) {
      // 中段不再由侧栏统一滚动，收起态图标轨需要自己滚。
      return SingleChildScrollView(
        primary: false,
        child: Padding(
          padding: EdgeInsets.only(top: 2, bottom: sp.sp1),
          child: Column(
            spacing: itemGap,
            children: [
              for (final item in items)
                CSidebarItem(
                  collapsed: true,
                  label: quickBarItemLabel(item),
                  expanded: const SizedBox.shrink(),
                  collapsedChild: WideSidebarRailButton(
                    selected: onHistoryPage && _isQuickItemActive(item, filter),
                    onTap: () => _selectQuickItem(item),
                    child: WideSidebarSwatch(color: quickBarItemColor(context, item)),
                  ),
                ),
            ],
          ),
        ),
      );
    }
    return Padding(
      padding: EdgeInsets.only(top: 2, bottom: sp.sp1),
      child: CFold(
        // 标题保持原位，条目区占满剩余高度自行滚动。
        fill: true,
        open: quickOpen,
        onChanged: (open) => setState(() => quickOpen = open),
        title: l10n.sidebarQuickAccess,
        icon: const Icon(Icons.bolt),
        action: CIconButton(
          size: .sm,
          icon: const Icon(Icons.tune),
          tooltip: l10n.sidebarQuickAccessManage,
          onPressed: () => showQuickBarManageDialog(
            context,
            items: quickBar.items,
            onSave: _saveQuickBarItems,
          ),
        ),
        child: ListView.separated(
          primary: false,
          padding: EdgeInsets.only(top: 2, bottom: sp.sp1),
          itemCount: items.length,
          separatorBuilder: (context, index) => const SizedBox(height: itemGap),
          itemBuilder: (context, i) => _buildQuickRow(context, items[i], filter, onHistoryPage),
        ),
      ),
    );
  }

  /// 展开态快捷条目行：色块与名称，「全部」尾部带锁标。
  Widget _buildQuickRow(
    BuildContext context,
    QuickBarItemConfig item,
    SearchFilter filter,
    bool onHistoryPage,
  ) {
    final colors = context.appColors;
    final sp = context.cSpacings;
    return CSwatchRow(
      color: quickBarItemColor(context, item),
      label: quickBarItemLabel(item),
      active: onHistoryPage && _isQuickItemActive(item, filter),
      onTap: () => _selectQuickItem(item),
      actionBuilder: item.isAll
          ? (_, active) => Icon(
              Icons.lock_outline,
              size: sp.iconSm,
              color: active ? colors.brand : colors.faint,
            )
          : null,
    );
  }

  /// 底部入口：历史由快捷栏承接，宽屏不展示的入口（如文件传输）跳过。
  Widget _buildFooter(
    BuildContext context,
    bool collapsed,
    List<HomeNavigationItemData> items,
  ) {
    return Column(
      spacing: itemGap,
      children: [
        for (var i = 0; i < items.length; i++)
          if (i != historyPageIndex && items[i].showInWide)
            CSidebarItem(
              collapsed: collapsed,
              label: items[i].label,
              expanded: WideSidebarFooterItem(
                icon: items[i].icon,
                label: items[i].label,
                selected: index == i,
                onTap: () => _onNavItemTap(i, items[i]),
              ),
              collapsedChild: WideSidebarRailButton(
                selected: index == i,
                onTap: () => _onNavItemTap(i, items[i]),
                child: Icon(items[i].icon),
              ),
            ),
      ],
    );
  }

  /// 底部入口点击
  void _onNavItemTap(int pageIndex, HomeNavigationItemData item) {
    if (item.key == settingsNavItemKey) {
      _openSettingsDialog();
      return;
    }
    _selectPage(pageIndex);
  }

  /// 打开设置弹窗：内容复用宽屏设置壳层（左导航 + 右内容）。
  void _openSettingsDialog() {
    dialogManager.frame(
      context,
      icon: Icons.settings,
      title: l10n.appSettings,
      width: settingsDialogSize.width,
      height: settingsDialogSize.height,
      scrollable: false,
      content: const SettingsTabletPage(),
    );
  }

  /// 快捷项激活态：全部要求无类型与标签筛选；类型与标签按各自条件匹配。
  bool _isQuickItemActive(QuickBarItemConfig item, SearchFilter filter) {
    if (item.isAll) {
      return filter.type == .all && filter.tags.isEmpty;
    }
    final tag = item.tag;
    if (tag != null) {
      return filter.tags.contains(tag);
    }
    return filter.type == item.type;
  }

  /// 切到历史页并应用快捷项筛选；条件未变化时不重复触发搜索。
  void _selectQuickItem(QuickBarItemConfig item) {
    final pageIndexNotifier = ref.read(homePageIndexProvider.notifier);
    pageIndexNotifier.set(historyPageIndex);
    final searchNotifier = ref.read(searchProvider.notifier);
    final filter = ref.read(searchProvider).filter;
    final tag = item.tag;
    final next = tag != null
        ? filter.copyWith(tags: {tag})
        : item.isAll
        ? filter.copyWith(type: .all, tags: {})
        : filter.copyWith(type: item.type);
    if (next.toString() == filter.toString()) {
      return;
    }
    searchNotifier.updateFilter(next);
  }

  /// 写库后等待配置重建完成，保证侧栏立即使用新顺序与颜色。
  Future<void> _saveQuickBarItems(List<QuickBarItemConfig> items) async {
    final version = DateTime.now().yyyyMMddHHmmss;
    final config = QuickBarConfig(version: version, items: items);
    final container = ProviderScope.containerOf(context, listen: false);
    final db = await container.read(appDbProvider.future);
    await db.configDao.addOrUpdate(.quickBarConfig, config.toString());
    await container.refresh(quickBarConfigProvider.future);
  }

  void _selectPage(int pageIndex) {
    final pageIndexNotifier = ref.read(homePageIndexProvider.notifier);
    pageIndexNotifier.set(pageIndex);
  }

  Widget _buildDrawer(BuildContext context, WidgetRef ref) {
    final drawer = ref.watch(drawerProvider);
    return MultiDrawer(
      controller: drawer.controller,
      width: drawer.width,
    );
  }
}
