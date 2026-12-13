import 'dart:async';

import 'package:clipshare/core/database/app_database.dart';
import 'package:clipshare/core/extensions/ref_extension.dart';
import 'package:clipshare/core/services/clipboard/clipboard_source_provider.dart';
import 'package:clipshare/core/services/device/device_provider.dart';
import 'package:clipshare/core/services/tag/tag_provider.dart';
import 'package:clipshare/core/settings/quick_bar/quick_bar_config.dart';
import 'package:clipshare/core/settings/quick_bar/quick_bar_config_provider.dart';
import 'package:clipshare/features/history/pages/history_window.dart';
import 'package:clipshare/features/history/providers/history_export_provider.dart';
import 'package:clipshare/features/history/providers/history_provider.dart';
import 'package:clipshare/features/history/providers/search_provider.dart';
import 'package:clipshare/features/history/widgets/filter/history_filter.dart';
import 'package:clipshare/features/history/widgets/history_list_view.dart';
import 'package:clipshare/features/history/widgets/history_multi_selection_controller.dart';
import 'package:clipshare/features/home/utils/quick_bar_filter.dart';
import 'package:clipshare/features/home/utils/quick_bar_visuals.dart';
import 'package:clipshare/l10n/l10n.dart';
import 'package:clipshare/shared/extensions/context_extension.dart';
import 'package:clipshare/shared/widgets/loading/loading.dart';
import 'package:clipshare_ui/clipshare_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

class HistoryPage extends ConsumerStatefulWidget {
  /// 小屏快捷浮层玻璃面板的 key，供布局测试定位。
  static const quickBarPanelKey = Key('history-quick-bar-panel');

  const HistoryPage({super.key});

  @override
  ConsumerState<HistoryPage> createState() => _HistoryPageState();
}

class _HistoryPageState extends ConsumerState<HistoryPage> {
  /// 小屏快捷浮层的固定高度；列表顶部按同一高度预留，保证首屏首卡不被遮挡。
  static const _quickBarOverlayHeight = 36.0;

  /// 快捷 chip 的垂直内边距；与文字行高共同决定胶囊高度。
  static const _quickBarChipVerticalPadding = 6.0;

  final _selectionController = HistoryMultiSelectionController();

  /// 列表滚动控制器；弹窗隐藏时由 HistoryWindow 复位到顶部。
  final _scrollController = ScrollController();
  var _grid = true;

  @override
  void initState() {
    super.initState();
    _selectionController.addListener(_onSelectionChanged);
  }

  void _onSelectionChanged() {
    if (mounted) {
      setState(() {});
    }
  }

  @override
  void dispose() {
    _selectionController.removeListener(_onSelectionChanged);
    _selectionController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _toggleSelection() {
    if (_selectionController.enabled) {
      _selectionController.clearAndExit();
      return;
    }
    _selectionController.enable();
  }

  void _toggleLayout() {
    setState(() => _grid = !_grid);
  }

  @override
  Widget build(BuildContext context) {
    // 弹窗与主窗口共享 ProviderScope，搜索状态按所在窗口隔离。
    final windowId = context.popupWindowId;
    final search = ref.watch(searchProvider(windowId));
    final searchNotifier = ref.read(searchProvider(windowId).notifier);

    //设备/标签/来源变化时刷新筛选数据源；新复制的来源需随 addOrUpdate 同步进筛选候选
    ref.listen(deviceProvider, (_, __) => searchNotifier.loadCondition());
    ref.listen(tagProvider, (_, __) => searchNotifier.loadCondition());
    ref.listen(clipboardSourceProvider, (_, __) => searchNotifier.loadCondition());

    //搜索态展示搜索结果，否则展示实时历史流
    final realtimeList = ref.watch(historiesProvider);
    final list = search.searching ? search.list : realtimeList;
    // 小屏悬浮导航叠在内容之上，列表底部留出可滚到导航上方的空间
    final compact = context.isCompactScreen;
    final listView = _buildList(context, search, list);

    if (!context.isMainWindow) {
      return HistoryWindow(
        listView: listView,
        selectionController: _selectionController,
        scrollController: _scrollController,
      );
    }

    if (compact) {
      return _buildCompactList(search, listView, list.length);
    }

    return _buildWideList(context, search, listView, list.length);
  }

  ///构建小屏历史页面
  Widget _buildCompactList(SearchState search, Widget listView, int length) {
    final windowId = context.popupWindowId;
    // 浮层与列表形成栈布局：浮层固定在页顶，列表内容从浮层下方滚动穿过。
    final searchNotifier = ref.read(searchProvider(windowId).notifier);
    // 小屏类别快捷区与宽屏侧栏共用同一快捷栏配置；加载中先按默认条目呈现。
    final quickBar = ref.watch(quickBarConfigProvider).value ?? QuickBarConfig.defaults;
    return Stack(
      children: [
        Positioned.fill(child: listView),
        Positioned(
          left: 0,
          right: 0,
          top: 0,
          child: _buildQuickBarOverlay(
            context,
            quickBar,
            search,
            searchNotifier,
            length,
          ),
        ),
      ],
    );
  }

  ///构建大屏历史页面
  Widget _buildWideList(BuildContext context, SearchState search, Widget listView, int length) {
    final sp = context.cSpacings;
    final windowId = context.popupWindowId;
    final searchNotifier = ref.read(searchProvider(windowId).notifier);
    return Padding(
      padding: EdgeInsets.fromLTRB(sp.sp5, sp.sp4, sp.sp5, sp.sp4),
      child: Column(
        spacing: sp.sp2,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _buildHeader(context, search, searchNotifier),
          if (_selectionController.enabled) _buildSelectionCount(context, length),
          Expanded(child: listView),
        ],
      ),
    );
  }

  Widget _buildList(BuildContext context, SearchState search, List<History> list) {
    final popup = !context.isMainWindow;
    final compact = context.isCompactScreen;
    final sp = context.cSpacings;
    final selectionEnabled = _selectionController.enabled;
    // 小屏快捷浮层叠在列表上方，列表顶部预留同等高度，滚动时卡片从浮层下方穿过；
    // 弹窗没有浮层，不预留该高度。
    final quickBarReservedTop = compact && !popup
        ? _quickBarReservedTop(context, selecting: selectionEnabled)
        : 0.0;
    // 小屏卡片与浮层左右同宽，底部让出悬浮导航；弹窗没有底部导航与浮层，
    // 工具行和快捷栏已在列表外占据空间，按普通页边距留白。
    EdgeInsets padding;
    if (popup) {
      padding = EdgeInsets.fromLTRB(sp.sp4, sp.sp2, sp.sp4, sp.sp6);
    } else if (compact) {
      padding = EdgeInsets.fromLTRB(
        sp.sp4,
        quickBarReservedTop,
        sp.sp4,
        context.compactNavContentInset,
      );
    } else {
      padding = const EdgeInsets.only(right: 2);
    }
    //用户主动查询期间用加载动画占位，避免列表闪烁
    final loading = search.searching && search.loading;
    if (loading) {
      return const Loading();
    }
    final windowId = context.popupWindowId;
    final historiesNotifier = ref.read(historiesProvider.notifier);
    final exportNotifier = ref.read(historyExportProvider.notifier);
    final searchNotifier = ref.read(searchProvider(windowId).notifier);
    return ClipListView(
      list: list,
      selectionController: _selectionController,
      grid: _grid,
      controller: _scrollController,
      padding: padding,
      refreshEdgeOffset: quickBarReservedTop,
      // 弹窗没有底部导航，FAB 不再上抬；卡片间距按原型取 sp3。
      fabBottomOffset: popup ? 0 : null,
      itemSpacing: popup ? sp.sp3 : null,
      onExport: (loadDataFunc) => exportNotifier.export(context, loadDataFunc),
      onLoadMoreData: () async {
        if (search.searching) {
          await searchNotifier.loadMore();
        } else {
          await historiesNotifier.loadMore();
        }
      },
      onRefresh: () async {
        if (search.searching) {
          await searchNotifier.refresh();
        } else {
          await historiesNotifier.refresh();
        }
      },
      onBackToTop: () async {
        if (search.searching) {
          await searchNotifier.trimToFirstPage();
        } else {
          await historiesNotifier.trimToFirstPage();
        }
      },
    );
  }

  /// 按当前筛选条件导出。
  void _exportAll() {
    final exportNotifier = ref.read(historyExportProvider.notifier);
    final windowId = context.popupWindowId;
    unawaited(
      exportNotifier.export(
        context,
        (lastId) {
          return ref.historyDao.getHistoriesPageByFilter(
            ref.read(searchProvider(windowId)).filter,
            true,
            lastId,
          );
        },
      ),
    );
  }

  /// 标题行与工具栏。
  Widget _buildHeader(
    BuildContext context,
    SearchState search,
    SearchNotifier searchNotifier,
  ) {
    final colors = context.appColors;
    final sp = context.cSpacings;
    // 整行空白处也属于输入框点击区域，避免点击行内空隙导致搜索框失焦。
    return Padding(
      padding: EdgeInsets.only(bottom: sp.sp3),
      child: Row(
        children: [
          Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                l10n.historyPageTitle,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: colors.ink,
                ),
              ),
              SizedBox(height: sp.sp1),
              Text(
                l10n.historyPageDesc,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 13, color: colors.muted),
              ),
            ],
          ),
          SizedBox(width: sp.sp6),
          Expanded(
            child: HistoryFilter(
              value: search.filter,
              devices: search.devices,
              tags: search.tags,
              sources: search.sources,
              onChanged: searchNotifier.updateFilter,
              onSearch: searchNotifier.search,
              onExport: _exportAll,
              selectionEnabled: _selectionController.enabled,
              onToggleSelection: _toggleSelection,
              grid: _grid,
              onToggleLayout: _toggleLayout,
            ),
          ),
        ],
      ),
    );
  }

  /// 多选数量条。
  Widget _buildSelectionCount(BuildContext context, int loaded) {
    final colors = context.appColors;
    return Text(
      l10n.historySelectedOf(_selectionController.selectedCount, loaded),
      style: TextStyle(fontSize: 13, color: colors.muted),
    );
  }

  /// 小屏列表顶部为快捷浮层预留的高度：浮层上下间距、面板高度，多选时再加数量条行。
  double _quickBarReservedTop(BuildContext context, {required bool selecting}) {
    final sp = context.cSpacings;
    final base = sp.sp2 + _quickBarOverlayHeight + sp.sp2;
    return selecting ? base + sp.sp2 + sp.sp6 : base;
  }

  /// 小屏快捷浮层：玻璃面板与多选数量条固定叠在列表上方。
  Widget _buildQuickBarOverlay(
    BuildContext context,
    QuickBarConfig quickBar,
    SearchState search,
    SearchNotifier searchNotifier,
    int loaded,
  ) {
    final sp = context.cSpacings;
    final radii = context.cRadii;
    final shadows = context.cShadows;
    // 玻璃面板自身不透点击：滚动到面板下方的卡片不能从玻璃空白处被误触。
    final panel = Listener(
      behavior: HitTestBehavior.opaque,
      child: SizedBox(
        key: HistoryPage.quickBarPanelKey,
        height: _quickBarOverlayHeight,
        child: CGlassSurface(
          small: true,
          borderRadius: radii.borderFull,
          boxShadow: shadows.pop,
          // 撑满面板高度：玻璃着色层跟随子内容尺寸，不撑满会只剩下半截模糊层并让 chip 偏上。
          // 宽度随条目收缩，条目超宽时在面板内横向滚动。
          child: Center(
            widthFactor: 1,
            child: _buildQuickChips(context, quickBar, search, searchNotifier),
          ),
        ),
      ),
    );
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: EdgeInsets.fromLTRB(sp.sp4, sp.sp2, sp.sp4, 0),
          // 面板宽度随内容收缩，水平居中；超出可用宽度时在两侧留白内滚动。
          child: Align(alignment: Alignment.center, child: panel),
        ),
        if (_selectionController.enabled)
          Padding(
            padding: EdgeInsets.fromLTRB(sp.sp4, sp.sp2, sp.sp4, 0),
            child: SizedBox(
              height: sp.sp6,
              child: Align(
                alignment: Alignment.centerLeft,
                child: _buildSelectionCount(context, loaded),
              ),
            ),
          ),
      ],
    );
  }

  /// 小屏类别快捷 chip 行：条目、顺序与颜色跟随快捷栏配置。
  Widget _buildQuickChips(
    BuildContext context,
    QuickBarConfig quickBar,
    SearchState search,
    SearchNotifier searchNotifier,
  ) {
    final sp = context.cSpacings;
    final radii = context.cRadii;
    final items = quickBar.normalizedItems();
    final filter = search.filter;
    return CChipRow(
      // 与面板的垂直留白一致（4）：内外胶囊端点同心，滚动内容由面板圆角裁切。
      padding: EdgeInsets.symmetric(horizontal: sp.sp1),
      chipPadding: EdgeInsets.symmetric(
        horizontal: sp.sp3,
        vertical: _quickBarChipVerticalPadding,
      ),
      // 未选中项与玻璃面板同底，仅选中项保留填充。
      chipBackgroundColor: Colors.transparent,
      chipBorderRadius: radii.borderFull,
      // 渐隐与外侧留白同宽，静止时首尾 chip 不被淡化。
      fadeExtent: sp.sp1,
      items: quickBarChipItems(context, items),
      selectedKey: activeQuickBarKey(items, filter),
      onChanged: (key) {
        final item = quickBarItemByKey(items, key);
        if (item == null) {
          return;
        }
        final next = applyQuickBarItemFilter(filter, item);
        // 条件未变化时不重复查询。
        if (next.toString() == filter.toString()) {
          return;
        }
        searchNotifier.updateFilter(next);
      },
    );
  }
}
