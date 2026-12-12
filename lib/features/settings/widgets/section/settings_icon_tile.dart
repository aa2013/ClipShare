import 'package:clipshare/shared/extensions/context_extension.dart';
import 'package:clipshare_ui/clipshare_ui.dart';
import 'package:material_ui/material_ui.dart';

/// 设置项前置图标底座：统一底色、圆角与字形比例。
class SettingsIconTile extends StatelessWidget {
  /// 图标底座默认边长，与原型设置列表的前置图标槽一致。
  static const double defaultSize = 28;

  /// 字形尺寸相对底座边长的比例，28 底座对应 16 图标。
  static const double _glyphRatio = 16 / 28;

  final IconData icon;
  final double size;

  const SettingsIconTile({
    super.key,
    required this.icon,
    this.size = defaultSize,
  });

  @override
  Widget build(BuildContext context) {
    const accentColor = Colors.blueGrey;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: accentColor.withValues(alpha: context.isDarkMode ? 0.20 : 0.14),
        borderRadius: context.cRadii.borderSm,
      ),
      child: Icon(icon, color: accentColor, size: size * _glyphRatio),
    );
  }
}
