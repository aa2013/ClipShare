import 'package:clipshare/features/data_cleanup/widgets/data_cleanup_hint_text.dart';
import 'package:clipshare/shared/extensions/context_extension.dart';
import 'package:clipshare_ui/clipshare_ui.dart';
import 'package:material_ui/material_ui.dart';

/// 数据清理的维度行：维度标签 + 取值控件。
///
/// 宽屏为「左侧定宽标签 + 右侧取值」；小屏宽度不足，改为「标签在上、取值在下」。
class DataCleanupFilterRow extends StatelessWidget {
  /// 宽屏下维度标签的固定宽度。
  static const double _labelWidth = 80;

  /// 宽屏下标签的顶部留白，使单行标签与 chip 行的首行对齐。
  static const double _labelTopPadding = 7;

  final String label;
  final Widget child;

  const DataCleanupFilterRow({
    super.key,
    required this.label,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    final sp = context.cSpacings;
    final labelWidget = DataCleanupHintText(label);
    if (context.isCompactScreen) {
      return Padding(
        padding: EdgeInsets.only(bottom: sp.sp3),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            labelWidget,
            SizedBox(height: sp.sp1),
            child,
          ],
        ),
      );
    }
    return Padding(
      padding: EdgeInsets.only(bottom: sp.sp2),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: _labelWidth,
            child: Padding(
              padding: const EdgeInsets.only(top: _labelTopPadding),
              child: labelWidget,
            ),
          ),
          SizedBox(width: sp.sp3),
          Expanded(child: child),
        ],
      ),
    );
  }
}
