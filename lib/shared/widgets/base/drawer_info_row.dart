import 'package:clipshare/shared/extensions/context_extension.dart';
import 'package:clipshare_ui/clipshare_ui.dart';
import 'package:material_ui/material_ui.dart';

/// 抽屉信息行：左侧字段名、右侧值。
///
/// 各业务抽屉共用的行布局；值的具体控件由调用方提供。
class DrawerInfoRow extends StatelessWidget {
  final String label;
  final Widget value;

  const DrawerInfoRow({
    super.key,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    final theme = context.currentTheme;
    final colors = context.appColors;
    final sp = context.cSpacings;
    return Padding(
      padding: EdgeInsets.symmetric(vertical: sp.sp2),
      child: Row(
        children: [
          Text(
            label,
            style: theme.textTheme.bodyMedium?.copyWith(color: colors.muted),
          ),
          SizedBox(width: sp.sp3),
          Expanded(
            child: Align(
              alignment: Alignment.centerRight,
              child: DefaultTextStyle.merge(
                style: theme.textTheme.bodyMedium?.copyWith(color: colors.ink),
                textAlign: TextAlign.right,
                child: value,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
