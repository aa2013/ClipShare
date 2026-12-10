import 'package:clipshare_ui/clipshare_ui.dart';
import 'package:material_ui/material_ui.dart';

/// 弹窗底部按钮行：左侧放图标或次要操作，右侧主操作右对齐。
///
/// 主操作放入内层 [Wrap]，窄屏或长文案时可纵向换行；不能直接把这些按钮
/// 交给 [CDialogPanel.actions] 的外层 Wrap，否则整行会被当成单个子项而失去换行能力。
class DialogFooterRow extends StatelessWidget {
  /// 左侧操作，例如扫码、测试连接、清除；为空时不占位。
  final List<Widget> leading;

  /// 右侧主操作，按 [Wrap] 右对齐。
  final List<Widget> actions;

  const DialogFooterRow({
    super.key,
    this.leading = const [],
    required this.actions,
  });

  @override
  Widget build(BuildContext context) {
    final sp = context.cSpacings;
    return Row(
      children: [
        for (final widget in leading) ...[
          widget,
          SizedBox(width: sp.sp2),
        ],
        Expanded(
          child: Wrap(
            alignment: WrapAlignment.end,
            spacing: sp.sp2,
            runSpacing: sp.sp2,
            children: actions,
          ),
        ),
      ],
    );
  }
}
