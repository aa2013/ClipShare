import 'package:clipshare/core/constants/app_constants.dart';
import 'package:clipshare/features/history/providers/search_provider.dart';
import 'package:clipshare/features/home/providers/drawer_provider.dart';
import 'package:clipshare/features/home/providers/home_page_index_provider.dart';
import 'package:clipshare/features/home/providers/navigation_provider.dart';
import 'package:clipshare/features/home/widgets/wide_sidebar_footer_item.dart';
import 'package:clipshare/features/home/widgets/wide_sidebar_rail_button.dart';
import 'package:clipshare/features/home/widgets/wide_sidebar_type_swatch.dart';
import 'package:clipshare/features/home/widgets/wide_status_bar_host.dart';
import 'package:clipshare/l10n/l10n.dart';
import 'package:clipshare/shared/constants/assets.dart';
import 'package:clipshare/shared/enums/history_content_type.dart';
import 'package:clipshare/shared/utils/consumer_wrapper.dart';
import 'package:clipshare/shared/utils/snackbar.dart';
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

  var extended = true;

  var quickOpen = true;

  int get index => ref.watch(homePageIndexProvider);

  @override
  Widget build(BuildContext context) {
    final navItems = ref.watch(homeNavigationItemsProvider);
    return Stack(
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
            size: CIconButtonSize.md,
            icon: const Icon(Icons.qr_code_2),
            tooltip: l10n.sidebarQrConnect,
            onPressed: () => _showComingSoon(context),
          ),
          SizedBox(width: sp.sp2),
          CIconButton(
            size: CIconButtonSize.md,
            icon: const Icon(Icons.chevron_left),
            tooltip: l10n.fold,
            onPressed: () => setState(() => extended = false),
          ),
        ],
      ),
    );
  }

  Widget _buildQuickBar(BuildContext context, bool collapsed) {
    final colors = context.appColors;
    final sp = context.cSpacings;
    final selectedType = ref.watch(
      searchProvider.select((state) => state.filter.type),
    );
    final onHistoryPage = index == historyPageIndex;
    const types = HistoryContentType.filterable;
    if (collapsed) {
      return Padding(
        padding: EdgeInsets.only(top: 2, bottom: sp.sp1),
        child: Column(
          spacing: itemGap,
          children: [
            for (final type in types)
              CSidebarItem(
                collapsed: true,
                label: type.label,
                expanded: const SizedBox.shrink(),
                collapsedChild: WideSidebarRailButton(
                  selected: onHistoryPage && selectedType == type,
                  onTap: () => _selectQuickType(type),
                  child: WideSidebarTypeSwatch(color: _typeColor(context, type)),
                ),
              ),
          ],
        ),
      );
    }
    return Padding(
      padding: EdgeInsets.only(top: 2, bottom: sp.sp1),
      child: CFold(
        open: quickOpen,
        onChanged: (open) => setState(() => quickOpen = open),
        title: l10n.sidebarQuickAccess,
        icon: const Icon(Icons.bolt),
        action: CIconButton(
          size: CIconButtonSize.sm,
          icon: const Icon(Icons.tune),
          tooltip: l10n.sidebarQuickAccessManage,
          onPressed: () => _showComingSoon(context),
        ),
        child: Padding(
          padding: EdgeInsets.only(top: 2, bottom: sp.sp1),
          child: Column(
            spacing: itemGap,
            children: [
              for (final type in types)
                CSwatchRow(
                  color: _typeColor(context, type),
                  label: type.label,
                  active: onHistoryPage && selectedType == type,
                  onTap: () => _selectQuickType(type),
                  actionBuilder: type == HistoryContentType.all
                      ? (_, active) => Icon(
                          Icons.lock_outline,
                          size: sp.iconSm,
                          color: active ? colors.brand : colors.faint,
                        )
                      : null,
                ),
            ],
          ),
        ),
      ),
    );
  }

  /// 底部入口
  Widget _buildFooter(
    BuildContext context,
    bool collapsed,
    List<HomeNavigationItemData> items,
  ) {
    return Column(
      spacing: itemGap,
      children: [
        for (var i = 0; i < items.length; i++)
          if (i != historyPageIndex)
            CSidebarItem(
              collapsed: collapsed,
              label: items[i].label,
              expanded: WideSidebarFooterItem(
                icon: items[i].icon,
                label: items[i].label,
                selected: index == i,
                onTap: () => _selectPage(i),
              ),
              collapsedChild: WideSidebarRailButton(
                selected: index == i,
                onTap: () => _selectPage(i),
                child: Icon(items[i].icon),
              ),
            ),
      ],
    );
  }

  Color _typeColor(BuildContext context, HistoryContentType type) {
    final colors = context.appColors;
    return switch (type) {
      HistoryContentType.all => colors.brandFill,
      HistoryContentType.text => colors.info,
      HistoryContentType.image => colors.success,
      HistoryContentType.file => colors.warning,
      HistoryContentType.sms => colors.danger,
      HistoryContentType.notification => colors.muted,
      HistoryContentType.unknown || HistoryContentType.richText => colors.muted,
    };
  }

  /// 切到历史页并应用类型筛选。
  void _selectQuickType(HistoryContentType type) {
    final pageIndexNotifier = ref.read(homePageIndexProvider.notifier);
    pageIndexNotifier.set(historyPageIndex);
    final searchNotifier = ref.read(searchProvider.notifier);
    final filter = ref.read(searchProvider).filter;
    searchNotifier.updateFilter(filter.copyWith(type: type));
  }

  void _selectPage(int pageIndex) {
    final pageIndexNotifier = ref.read(homePageIndexProvider.notifier);
    pageIndexNotifier.set(pageIndex);
  }

  void _showComingSoon(BuildContext context) {
    snackbar.custom(context, l10n.featureComingSoon, Colors.blueGrey);
  }

  Widget _buildDrawer(BuildContext context, WidgetRef ref) {
    final drawer = ref.watch(drawerProvider);
    return MultiDrawer(
      controller: drawer.controller,
      width: drawer.width,
    );
  }
}
