import 'package:clipshare/core/database/tables/app_info.dart';
import 'package:clipshare/core/database/tables/device.dart';
import 'package:clipshare/features/history/widgets/filter/filter_detail.dart';
import 'package:clipshare/l10n/l10n.dart';
import 'package:clipshare/shared/models/history/search_filter.dart';
import 'package:clipshare/shared/utils/dialog.dart';
import 'package:clipshare_ui/clipshare_ui.dart';
import 'package:material_ui/material_ui.dart';

/// 筛选弹窗宽度，与原型面板一致。
const double _filterDialogWidth = 380;

/// 筛选弹窗最大高度，条件较多时表单内部滚动。
const double _filterDialogMaxHeight = 560;

/// 打开历史高级筛选弹窗。
///
/// 弹窗内维护草稿：条件变化只改本地副本，确认时通过 [onApply] 回写并触发 [onSearch]，
/// 取消、Esc 或点击遮罩一律丢弃。
void showHistoryFilterDialog(
  BuildContext context, {
  required SearchFilter value,
  required List<Device> devices,
  required List<String> tags,
  required List<AppInfo> sources,
  required ValueChanged<SearchFilter> onApply,
  required VoidCallback onSearch,
}) {
  dialogManager.open(
    context,
    _HistoryFilterDialog(
      value: value,
      devices: devices,
      tags: tags,
      sources: sources,
      onApply: onApply,
      onSearch: onSearch,
    ),
  );
}

/// 筛选弹窗：面板标题、表单单据与底部重置/确定按钮。
class _HistoryFilterDialog extends StatefulWidget {
  final SearchFilter value;
  final List<Device> devices;
  final List<String> tags;
  final List<AppInfo> sources;
  final ValueChanged<SearchFilter> onApply;
  final VoidCallback onSearch;

  const _HistoryFilterDialog({
    required this.value,
    required this.devices,
    required this.tags,
    required this.sources,
    required this.onApply,
    required this.onSearch,
  });

  @override
  State<_HistoryFilterDialog> createState() => _HistoryFilterDialogState();
}

class _HistoryFilterDialogState extends State<_HistoryFilterDialog> {
  /// 面板内的草稿条件，确认前不写入搜索状态。
  late SearchFilter _draft;

  /// 表单代次：重置时重建表单，清空会话内新建的标签与置前排序状态。
  var _formGeneration = 0;

  @override
  void initState() {
    super.initState();
    _draft = widget.value;
  }

  /// 重置草稿；不关闭弹窗，也不立即触发搜索。
  void _reset() {
    setState(() {
      _draft = SearchFilter();
      _formGeneration++;
    });
  }

  /// 提交草稿并关闭弹窗。
  void _apply() {
    widget.onApply(_draft);
    widget.onSearch();
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final sp = context.cSpacings;
    return CDialogPanel(
      title: l10n.moreFilter,
      maxWidth: _filterDialogWidth,
      maxHeight: _filterDialogMaxHeight,
      padding: EdgeInsets.all(sp.sp5),
      titleGap: sp.sp2,
      bodyGap: sp.sp3,
      actionsGap: sp.sp4,
      body: SingleChildScrollView(
        child: FilterDetail(
          key: ValueKey(_formGeneration),
          value: _draft,
          devices: widget.devices,
          tags: widget.tags,
          sources: widget.sources,
          onChanged: (filter) => setState(() => _draft = filter),
        ),
      ),
      actions: [
        CButton(
          label: l10n.reset,
          tone: CButtonTone.plain,
          onPressed: _reset,
        ),
        CButton(
          label: l10n.confirm,
          onPressed: _apply,
        ),
      ],
    );
  }
}
