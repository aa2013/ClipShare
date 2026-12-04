import 'package:clipshare/core/database/tables/app_info.dart';
import 'package:clipshare/core/database/tables/device.dart';
import 'package:clipshare/features/history/widgets/filter/filter_detail.dart';
import 'package:clipshare/l10n/l10n.dart';
import 'package:clipshare/shared/extensions/context_extension.dart';
import 'package:clipshare/shared/models/search_filter.dart';
import 'package:clipshare_ui/clipshare_ui.dart';
import 'package:flutter/material.dart';
import 'package:window_manager/window_manager.dart';

/// 历史页工具栏：搜索、更多筛选、导出、布局切换与多选。
class HistoryFilter extends StatefulWidget {
  final SearchFilter value;
  final List<Device> devices;
  final List<String> tags;
  final List<AppInfo> sources;
  final ValueChanged<SearchFilter> onChanged;
  final VoidCallback onSearch;
  final VoidCallback? onExport;
  final void Function(Widget detail)? onShowDetail;
  final bool selectionEnabled;
  final VoidCallback onToggleSelection;
  final bool grid;
  final VoidCallback onToggleLayout;

  const HistoryFilter({
    super.key,
    required this.value,
    required this.devices,
    required this.tags,
    required this.sources,
    required this.onChanged,
    required this.onSearch,
    required this.selectionEnabled,
    required this.onToggleSelection,
    required this.grid,
    required this.onToggleLayout,
    this.onExport,
    this.onShowDetail,
  });

  @override
  State<HistoryFilter> createState() => _HistoryFilterState();
}

class _HistoryFilterState extends State<HistoryFilter> {
  late final TextEditingController _textController;

  @override
  void initState() {
    super.initState();
    _textController = TextEditingController(text: widget.value.content);
    _textController.addListener(_rebuild);
  }

  @override
  void didUpdateWidget(covariant HistoryFilter oldWidget) {
    super.didUpdateWidget(oldWidget);
    // 外部重置搜索条件时同步输入框；避免覆盖用户正在输入的内容。
    if (widget.value.content != oldWidget.value.content &&
        widget.value.content != _textController.text) {
      _textController.text = widget.value.content;
    }
  }

  @override
  void dispose() {
    _textController
      ..removeListener(_rebuild)
      ..dispose();
    super.dispose();
  }

  void _rebuild() {
    if (mounted) {
      setState(() {});
    }
  }

  /// 是否存在搜索框以外的筛选条件。
  bool get _hasMoreCondition => widget.value.hasDetailCondition;

  /// 打开更多筛选面板：宽屏走外部注入的 [HistoryFilter.onShowDetail]，
  /// 否则弹出底部弹窗。
  void _openFilterDetail(BuildContext context) {
    final detail = FilterDetailSheet(
      value: widget.value,
      devices: widget.devices,
      tags: widget.tags,
      sources: widget.sources,
      onChanged: widget.onChanged,
      onConfirm: widget.onSearch,
      onClose: null,
    );
    if (!context.isCompactScreen) {
      widget.onShowDetail?.call(detail);
      return;
    }
    showModalBottomSheet(
      isScrollControlled: true,
      clipBehavior: Clip.antiAlias,
      context: context,
      builder: (sheetContext) => FilterDetailSheet(
        value: widget.value,
        devices: widget.devices,
        tags: widget.tags,
        sources: widget.sources,
        onChanged: widget.onChanged,
        onConfirm: widget.onSearch,
        onClose: () => Navigator.of(sheetContext).pop(),
      ),
    );
  }

  /// 清除搜索词。
  void _clearSearch() {
    _textController.clear();
    widget.onChanged(widget.value.copyWith(content: ''));
  }

  @override
  Widget build(BuildContext context) {
    final sp = context.cSpacings;
    return Row(
      spacing: sp.sp3,
      children: [
        Expanded(child: _buildSearch(context)),
        _buildFilterButton(context),
        if (widget.onExport != null)
          CIconButton(
            size: CIconButtonSize.md,
            icon: const Icon(Icons.download_outlined),
            tooltip: l10n.export2Excel,
            onPressed: widget.onExport,
          ),
        CIconButton(
          size: CIconButtonSize.md,
          icon: Icon(widget.grid ? Icons.filter_list : Icons.grid_view),
          tooltip: widget.grid ? l10n.historySwitchToList : l10n.historySwitchToGrid,
          onPressed: widget.onToggleLayout,
        ),
        CIconButton(
          size: CIconButtonSize.md,
          icon: const Icon(Icons.checklist),
          tooltip: l10n.multiSelect,
          selected: widget.selectionEnabled,
          onPressed: widget.onToggleSelection,
        ),
      ],
    );
  }

  Widget _buildSearch(BuildContext context) {
    final colors = context.appColors;
    final hasText = _textController.text.isNotEmpty;
    return Listener(
      onPointerDown: (_) => windowManager.focus(),
      child: CInput(
        controller: _textController,
        placeholder: l10n.historySearchPlaceholder,
        prefixIcon: const Icon(Icons.search),
        trailing: hasText ? _buildClearButton(colors) : null,
        onChanged: (text) => widget.onChanged(widget.value.copyWith(content: text)),
        onSubmitted: (text) {
          widget.onChanged(widget.value.copyWith(content: text));
          widget.onSearch();
        },
      ),
    );
  }

  /// 清除搜索词。
  Widget _buildClearButton(AppColors colors) {
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: _clearSearch,
        child: Padding(
          padding: const EdgeInsets.all(4),
          child: Icon(Icons.close, size: 12, color: colors.faint),
        ),
      ),
    );
  }

  Widget _buildFilterButton(BuildContext context) {
    final colors = context.appColors;
    return Stack(
      clipBehavior: Clip.none,
      children: [
        CIconButton(
          size: CIconButtonSize.md,
          icon: const Icon(Icons.filter_alt_outlined),
          tooltip: l10n.moreFilter,
          onPressed: () => _openFilterDetail(context),
        ),
        if (_hasMoreCondition)
          Positioned(
            top: 3,
            right: 3,
            child: Container(
              width: 6,
              height: 6,
              decoration: BoxDecoration(
                color: colors.brandFill,
                shape: BoxShape.circle,
              ),
            ),
          ),
      ],
    );
  }
}