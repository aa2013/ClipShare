import 'dart:async';
import 'dart:math';

import 'package:clipshare/core/database/app_database_provider.dart';
import 'package:clipshare/core/services/device/device_provider.dart';
import 'package:clipshare/core/services/tag/tag_provider.dart';
import 'package:clipshare/features/history/providers/history_export_provider.dart';
import 'package:clipshare/features/history/providers/history_provider.dart';
import 'package:clipshare/features/history/providers/search_provider.dart';
import 'package:clipshare/features/history/utils/history_content_type_color.dart';
import 'package:clipshare/features/history/widgets/filter/history_filter.dart';
import 'package:clipshare/features/history/widgets/history_list_view.dart';
import 'package:clipshare/features/history/widgets/history_multi_selection_controller.dart';
import 'package:clipshare/features/home/providers/drawer_provider.dart';
import 'package:clipshare/l10n/l10n.dart';
import 'package:clipshare/shared/enums/history_content_type.dart';
import 'package:clipshare/shared/extensions/context_extension.dart';
import 'package:clipshare/shared/widgets/loading/loading.dart';
import 'package:clipshare_ui/clipshare_ui.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class HistoryPage extends ConsumerStatefulWidget {
  const HistoryPage({super.key});

  @override
  ConsumerState<HistoryPage> createState() => _HistoryPageState();
}

class _HistoryPageState extends ConsumerState<HistoryPage> {
  final _selectionController = HistoryMultiSelectionController();
  var _grid = false;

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
    final realtimeList = ref.watch(historiesProvider);
    final searchNotifier = ref.read(searchProvider.notifier);
    final historiesNotifier = ref.read(historiesProvider.notifier);
    final exportNotifier = ref.read(historyExportProvider.notifier);

    //设备/标签变化时刷新筛选数据源
    ref.listen(deviceProvider, (_, __) => searchNotifier.loadCondition());
    ref.listen(tagProvider, (_, __) => searchNotifier.loadCondition());

    //搜索态展示搜索结果，否则展示实时历史流
    final list = search.searching ? search.list : realtimeList;
    //用户主动查询期间用加载动画占位，避免列表闪烁
    final showLoading = search.searching && search.loading;
    final listContent = showLoading
        ? const Loading()
        : ClipListView(
            list: list,
            selectionController: _selectionController,
            grid: _grid,
            padding: const EdgeInsets.only(right: 2),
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
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _buildTypeChips(context, search, searchNotifier),
          if (_selectionController.enabled)
            _buildSelectionCount(context, list.length),
          Expanded(child: listContent),
        ],
      );
    }

    final sp = context.cSpacings;
    return Padding(
      padding: EdgeInsets.fromLTRB(sp.sp5, sp.sp4, sp.sp5, sp.sp4),
      child: Column(
        spacing: sp.sp2,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _buildHeader(context, search, searchNotifier),
          if (_selectionController.enabled)
            _buildSelectionCount(context, list.length),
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
          final db = ref.read(appDbProvider).requireValue;
          return db.historyDao.getHistoriesPageByFilter(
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
    return Padding(
      padding: EdgeInsets.only(bottom: sp.sp3),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final titleWidth = min(280.0, constraints.maxWidth * 0.4);
          return Row(
            children: [
              SizedBox(
                width: titleWidth,
                child: Column(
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
                  onShowDetail: (detail) =>
                      ref.read(drawerProvider).controller.push(detail, null),
                  selectionEnabled: _selectionController.enabled,
                  onToggleSelection: _toggleSelection,
                  grid: _grid,
                  onToggleLayout: _toggleLayout,
                ),
              ),
            ],
          );
        },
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

  /// 小屏类别 chip 行。
  Widget _buildTypeChips(
    BuildContext context,
    SearchState search,
    SearchNotifier searchNotifier,
  ) {
    const types = HistoryContentType.filterable;
    return CChipRow(
      items: [
        for (final type in types)
          CChipRowItem(
            key: type.value,
            label: type.label,
            color: historyContentTypeColor(context, type),
          ),
      ],
      selectedKey: search.filter.type.value,
      onChanged: (key) {
        final type = types.firstWhere(
          (item) => item.value == key,
          orElse: () => HistoryContentType.all,
        );
        searchNotifier.updateFilter(search.filter.copyWith(type: type));
      },
    );
  }
}