import 'package:clipshare_ui/clipshare_ui.dart';
import 'package:material_ui/material_ui.dart';

class SettingHeader<T> extends StatelessWidget {
  final String title;
  final IconData icon;
  final EdgeInsets? padding;
  final Widget? tips;

  const SettingHeader({
    super.key,
    required this.icon,
    required this.title,
    this.padding,
    this.tips,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final sp = context.cSpacings;
    return Padding(
      padding: padding ?? const EdgeInsets.all(8),
      child: IntrinsicHeight(
        child: Row(
          children: [
            Icon(icon, size: sp.iconSm, color: colors.muted),
            const SizedBox(width: 5),
            Text(title, style: TextStyle(fontSize: CTextTheme.fs100, color: colors.muted)),
            const SizedBox(width: 5),
            if (tips != null) tips!,
          ],
        ),
      ),
    );
  }
}
