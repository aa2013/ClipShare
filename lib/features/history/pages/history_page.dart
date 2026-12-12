import 'dart:async';

import 'package:clipshare/core/extensions/ref_extension.dart';
import 'package:clipshare/core/services/clipboard/clipboard_source_provider.dart';
import 'package:clipshare/core/services/device/device_provider.dart';
import 'package:clipshare/core/services/tag/tag_provider.dart';
import 'package:clipshare/core/settings/quick_bar/quick_bar_config.dart';
import 'package:clipshare/core/settings/quick_bar/quick_bar_config_provider.dart';
import 'package:clipshare/core/settings/quick_bar/quick_bar_item_config.dart';
import 'package:clipshare/features/history/providers/history_export_provider.dart';
import 'package:clipshare/features/history/providers/history_provider.dart';
import 'package:clipshare/features/history/providers/history_search_ui_provider.dart';
import 'package:clipshare/features/history/providers/search_provider.dart';
import 'package:clipshare/features/history/widgets/filter/history_filter.dart';
import 'package:clipshare/features/history/widgets/history_list_view.dart';
import 'package:clipshare/features/history/widgets/history_multi_selection_controller.dart';
import 'package:clipshare/features/history/widgets/search/history_search_view.dart';
import 'package:clipshare/features/home/utils/quick_bar_filter.dart';
import 'package:clipshare/features/home/utils/quick_bar_visuals.dart';
import 'package:clipshare/l10n/l10n.dart';
import 'package:clipshare/shared/extensions/context_extension.dart';
import 'package:clipshare/shared/models/search_filter.dart';
import 'package:clipshare/shared/widgets/loading/loading.dart';
import 'package:clipshare_ui/clipshare_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

class HistoryPage extends ConsumerStatefulWidget {
  const HistoryPage({super.key});

  @override
  ConsumerState<HistoryPage> createState() => _HistoryPageState();
}

class _HistoryPageState extends ConsumerState<HistoryPage> {
  final _selectionController = HistoryMultiSelectionController();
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
    final search = ref.watch(searchProvider);
    // 小屏类别快捷区与宽屏侧栏共用同一快捷栏配置；加载中先按默认条目呈现。
    final quickBar = ref.watch(quickBarConfigProvider).value ?? QuickBarConfig.defaults;
    final realtimeList = ref.watch(historiesProvider);
    final searchNotifier = ref.read(searchProvider.notifier);
    final historiesNotifier = ref.read(historiesProvider.notifier);
    final exportNotifier = ref.read(historyExportProvider.notifier);

    //设备/标签/来源变化时刷新筛选数据源；新复制的来源需随 addOrUpdate 同步进筛选候选
    ref.listen(deviceProvider, (_, __) => searchNotifier.loadCondition());
    ref.listen(tagProvider, (_, __) => searchNotifier.loadCondition());
    ref.listen(clipboardSourceProvider, (_, __) => searchNotifier.loadCondition());

    //搜索态展示搜索结果，否则展示实时历史流
    final list = search.searching ? search.list : realtimeList;
    //用户主动查询期间用加载动画占位，避免列表闪烁
    final showLoading = search.searching && search.loading;
    // 小屏悬浮导航叠在内容之上，列表底部留出可滚到导航上方的空间
    final compact = context.isCompactScreen;
    final sp = context.cSpacings;
    // 小屏卡片与节栏、类别 chip 行同宽对齐，底部让出悬浮导航
    final listPadding = compact
        ? EdgeInsets.fromLTRB(
            sp.sp4,
            sp.sp2,
            sp.sp4,
            context.compactNavContentInset,
          )
        : const EdgeInsets.only(right: 2);
    final listContent = showLoading
        ? const Loading()
        : ClipListView(
            list: list,
            selectionController: _selectionController,
            grid: _grid,
            padding: listPadding,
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

    if (context.isCompactScreen) {
      // 搜索页整面替换列表与类别快捷栏，关键词与条件由顶栏搜索行和表单共同维护。
      final searchOpen = ref.watch(
        historySearchUiProvider.select((state) => state.open),
      );
      if (searchOpen) {
        return const HistorySearchView();
      }
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _buildQuickChips(context, quickBar, search, searchNotifier),
          if (_selectionController.enabled)
            Padding(
              padding: EdgeInsets.symmetric(horizontal: sp.sp4),
              child: _buildSelectionCount(context, list.length),
            ),
          Expanded(child: listContent),
        ],
      );
    }

    return Padding(
      padding: EdgeInsets.fromLTRB(sp.sp5, sp.sp4, sp.sp5, sp.sp4),
      child: Column(
        spacing: sp.sp2,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _buildHeader(context, search, searchNotifier),
          if (_selectionController.enabled) _buildSelectionCount(context, list.length),
          Expanded(child: listContent),
        ],
      ),
    );
  }

  /// 按当前筛选条件导出。
  void _exportAll() {
    final exportNotifier = ref.read(historyExportProvider.notifier);
    unawaited(
      exportNotifier.export(
        context,
        (lastId) {
          return ref.historyDao.getHistoriesPageByFilter(
            ref.read(searchProvider).filter,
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

  /// 小屏类别快捷 chip 行：条目、顺序与颜色跟随快捷栏配置。
  Widget _buildQuickChips(
    BuildContext context,
    QuickBarConfig quickBar,
    SearchState search,
    SearchNotifier searchNotifier,
  ) {
    final items = quickBar.normalizedItems();
    final filter = search.filter;
    return CChipRow(
      items: [
        for (final item in items)
          CChipRowItem(
            key: item.key,
            label: quickBarItemLabel(item),
            color: quickBarItemColor(context, item),
          ),
      ],
      selectedKey: _activeQuickBarKey(items, filter),
      onChanged: (key) {
        final item = _quickBarItemByKey(items, key);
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

/// 当前筛选命中的快捷项 key；条件来自搜索表单且无对应条目时返回空串，不高亮任何 chip。
String _activeQuickBarKey(
  List<QuickBarItemConfig> items,
  SearchFilter filter,
) {
  for (final item in items) {
    if (isQuickBarItemActive(item, filter)) {
      return item.key;
    }
  }
  return '';
}

/// 按快捷项 key 查找条目；未知 key 返回 null。
QuickBarItemConfig? _quickBarItemByKey(
  List<QuickBarItemConfig> items,
  String key,
) {
  for (final item in items) {
    if (item.key == key) {
      return item;
    }
  }
  return null;
}
