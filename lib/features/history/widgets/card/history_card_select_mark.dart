import 'package:clipshare_ui/clipshare_ui.dart';
import 'package:material_ui/material_ui.dart';

/// 多选模式卡片右上角的勾选标记：未选为淡圆占位，选中后填充品牌色并显示勾。
///
/// 标记本身不处理点击，指针事件统一落到整卡，保证多选态任意位置点击语义一致。
class HistoryCardSelectMark extends StatelessWidget {
  /// 标记外圈直径，与卡片右上操作钮同处一条基线。
  static const size = 20.0;

  /// 勾图标尺寸。
  static const iconSize = 14.0;

  /// 未选中态的占位底色透明度。
  static const unselectedAlpha = 0.10;

  final bool selected;

  const HistoryCardSelectMark({
    super.key,
    required this.selected,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final motion = context.cMotion;
    return AnimatedContainer(
      duration: motion.micro,
      curve: motion.ease,
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: selected
            ? colors.brandFill
            : colors.ink.withValues(alpha: unselectedAlpha),
        shape: BoxShape.circle,
      ),
      child: selected
          ? Icon(
              Icons.check,
              size: iconSize,
              color: colors.onBrand,
            )
          : null,
    );
  }
}
