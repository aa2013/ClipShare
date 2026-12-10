import 'package:clipshare/shared/extensions/context_extension.dart';
import 'package:clipshare_ui/clipshare_ui.dart';
import 'package:material_ui/material_ui.dart';

/// 设置导航项：图标 + 文字，选中时为不透明品牌浅底。
class SettingsNavItem extends StatelessWidget {
  /// 与原型分类项一致的行高。
  static const _height = 36.0;

  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const SettingsNavItem({
    super.key,
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final radii = context.cRadii;
    final sp = context.cSpacings;
    final foreground = selected ? colors.brandSoftInk : colors.ink2;
    return CRowTile(
      radius: radii.borderMd,
      height: _height,
      hoverTint: colors.stateHover,
      selected: selected,
      selectedTint: colors.brandSoft,
      splashColor: foreground.withValues(alpha: 0.14),
      onTap: onTap,
      padding: EdgeInsets.symmetric(horizontal: sp.sp3),
      child: Row(
        children: [
          Icon(
            icon,
            size: sp.iconMd,
            color: selected ? colors.brandSoftInk : colors.muted,
          ),
          SizedBox(width: sp.sp3),
          Expanded(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: context.textTheme.bodyMedium!.copyWith(
                fontWeight: selected ? FontWeight.w500 : FontWeight.w400,
                color: foreground,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
