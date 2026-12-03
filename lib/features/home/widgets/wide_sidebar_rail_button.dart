import 'package:clipshare_ui/clipshare_ui.dart';
import 'package:flutter/material.dart';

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
    final motion = context.cMotion;
    final selected = widget.selected;
    final background = selected
        ? colors.brandSoft
        : (_hovered ? colors.stateHover : colors.stateHover.withValues(alpha: 0));
    final foreground = selected
        ? colors.brandSoftInk
        : (_hovered ? colors.ink : colors.ink2);
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: radii.borderMd,
        hoverColor: Colors.transparent,
        splashColor: foreground.withValues(alpha: 0.14),
        onHover: (hovered) => setState(() => _hovered = hovered),
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: motion.micro,
          curve: motion.ease,
          width: size,
          height: size,
          decoration: BoxDecoration(
            color: background,
            borderRadius: radii.borderMd,
          ),
          child: IconTheme(
            data: IconThemeData(size: sp.iconMd, color: foreground),
            child: Center(child: widget.child),
          ),
        ),
      ),
    );
  }
}