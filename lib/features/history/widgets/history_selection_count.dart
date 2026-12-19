import 'package:clipshare/l10n/l10n.dart';
import 'package:clipshare_ui/clipshare_ui.dart';
import 'package:material_ui/material_ui.dart';

/// 多选数量文字：已选数量 / 已加载数量，历史弹窗与历史页共用。
class HistorySelectionCount extends StatelessWidget {
  const HistorySelectionCount({
    super.key,
    required this.count,
    required this.total,
  });

  /// 已选中的记录数。
  final int count;

  /// 当前列表已加载的记录数。
  final int total;

  @override
  Widget build(BuildContext context) {
    return Text(
      l10n.historySelectedOf(count, total),
      style: TextStyle(fontSize: 13, color: context.appColors.muted),
    );
  }
}
