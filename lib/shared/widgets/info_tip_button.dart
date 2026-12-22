import 'package:clipshare/l10n/l10n.dart';
import 'package:clipshare/shared/utils/dialog.dart';
import 'package:clipshare_ui/clipshare_ui.dart';
import 'package:material_ui/material_ui.dart';

/// 行内说明按钮：统一 xs 尺寸、蓝灰 info 图标，点击弹出说明提示弹窗。
class InfoTipButton extends StatelessWidget {
  /// 说明弹窗正文；提供 [onPressed] 时可为空。
  final String? text;

  /// 悬停提示文案；为空时使用通用「说明」。
  final String? tooltip;

  /// 说明弹窗正文是否可选中复制。
  final bool selectable;

  /// 自定义点击行为；为空时按 [text] 弹出说明弹窗。
  final VoidCallback? onPressed;

  /// 图标颜色；默认蓝灰，传 null 时沿用 [CIconButton] 默认图标色。
  final Color? color;

  const InfoTipButton({
    super.key,
    this.text,
    this.tooltip,
    this.selectable = false,
    this.onPressed,
    this.color = Colors.blueGrey,
  }) : assert(text != null || onPressed != null, 'text 与 onPressed 至少提供一个');

  @override
  Widget build(BuildContext context) {
    return CIconButton(
      size: .xs,
      color: color,
      tooltip: tooltip ?? l10n.explain,
      icon: const Icon(Icons.info_outline),
      onPressed: onPressed ?? () {
        dialogManager.tips(
          context,
          text: text!,
          selectable: selectable,
        );
      },
    );
  }
}
