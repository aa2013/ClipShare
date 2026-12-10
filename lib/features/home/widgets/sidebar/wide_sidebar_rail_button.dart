import 'package:clipshare_ui/clipshare_ui.dart';
import 'package:material_ui/material_ui.dart';

/// 侧栏折叠态图标轨按钮。
class WideSidebarRailButton extends StatefulWidget {
  const WideSidebarRailButton({
    super.key,
    required this.selected,
    required this.onTap,
    required this.child,
  });

  final bool selected;
  final VoidCallback onTap;

  /// 图标或色块。
  final Widget child;

  @override
  State<WideSidebarRailButton> createState() => _WideSidebarRailButtonState();
}

class _WideSidebarRailButtonState extends State<WideSidebarRailButton> {
  static const size = 40.0;

  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final radii = context.cRadii;
    final sp = context.cSpacings;
    final selected = widget.selected;
    final foreground = selected
        ? colors.brandSoftInk
        : (_hovered ? colors.ink : colors.ink2);
    return SizedBox(
      width: size,
      height: size,
      child: CRowTile(
        radius: radii.borderMd,
        animated: true,
        hoverTint: colors.stateHover,
        selected: selected,
        selectedTint: colors.brandSoft,
        splashColor: foreground.withValues(alpha: 0.14),
        onHoverChanged: (hovered) => setState(() => _hovered = hovered),
        onTap: widget.onTap,
        child: IconTheme(
          data: IconThemeData(size: sp.iconMd, color: foreground),
          child: Center(child: widget.child),
        ),
      ),
    );
  }
}