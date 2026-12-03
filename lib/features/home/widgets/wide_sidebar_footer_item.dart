import 'package:clipshare_ui/clipshare_ui.dart';
import 'package:flutter/material.dart';

/// 侧栏底部入口行。
class WideSidebarFooterItem extends StatefulWidget {
  const WideSidebarFooterItem({
    super.key,
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  State<WideSidebarFooterItem> createState() => _WideSidebarFooterItemState();
}

class _WideSidebarFooterItemState extends State<WideSidebarFooterItem> {
  static const minHeight = 40.0;

  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final radii = context.cRadii;
    final sp = context.cSpacings;
    final motion = context.cMotion;
    final selected = widget.selected;
    final background = selected
        ? colors.brandSoftNav
        : (_hovered ? colors.stateHover : Colors.transparent);
    final foreground = selected
        ? colors.brandSoftInk
        : (_hovered ? colors.ink : colors.ink2);
    final iconColor = selected
        ? colors.brandSoftInk
        : (_hovered ? colors.brand : colors.muted);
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
          constraints: const BoxConstraints(minHeight: minHeight),
          padding: EdgeInsets.symmetric(horizontal: sp.sp2),
          decoration: BoxDecoration(
            color: background,
            borderRadius: radii.borderMd,
          ),
          child: Row(
            children: [
              Icon(widget.icon, size: sp.iconMd, color: iconColor),
              SizedBox(width: sp.sp3),
              Expanded(
                child: Text(
                  widget.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: selected ? FontWeight.w500 : FontWeight.w400,
                    color: foreground,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}