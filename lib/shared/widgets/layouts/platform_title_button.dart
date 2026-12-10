import 'dart:io';

import 'package:clipshare/shared/extensions/context_extension.dart';
import 'package:clipshare_ui/clipshare_ui.dart';
import 'package:material_ui/material_ui.dart';

class PlatformTitleButton extends StatefulWidget {
  final VoidCallback? onTap;
  final Color? hoverColor;
  final Color? iconColor;
  final Color? hoveredIconColor;
  final double size;
  final IconData icon;

  const PlatformTitleButton({
    super.key,
    required this.size,
    required this.icon,
    this.onTap,
    this.hoverColor,
    this.iconColor,
    this.hoveredIconColor,
  });

  @override
  State<StatefulWidget> createState() => _PlatformTitleButtonState();
}

class _PlatformTitleButtonState extends State<PlatformTitleButton> {
  bool _isHovered = false;

  @override
  Widget build(BuildContext context) {
    final theme = context.currentTheme;
    final colors = context.appColors;
    final radii = context.cRadii;
    final onTap = widget.onTap;
    return _buildButton(
      // 不可点击时不反馈悬停，避免出现看似可用的假按钮。
      isHovered: _isHovered && onTap != null,
      hoverColor: onTap == null ? Colors.transparent : widget.hoverColor ?? colors.stageHover,
      iconColor: widget.iconColor ?? _resolveDefaultIconColor(theme),
      icon: widget.icon,
      border: Platform.isLinux ? const CircleBorder() : RoundedRectangleBorder(borderRadius: radii.borderSm),
      onHover: (value) => setState(() => _isHovered = value),
      onTap: onTap,
    );
  }

  /// 根据当前主题解析标题栏按钮的默认图标色，保证自定义标题栏在明暗主题下都有足够对比度。
  Color _resolveDefaultIconColor(ThemeData theme) {
    return theme.appBarTheme.foregroundColor ?? theme.iconTheme.color ?? theme.colorScheme.onSurface;
  }

  /// 构建平台标题栏按钮，Linux 使用圆形悬浮区域以贴近系统窗口按钮样式，其余平台沿用窗口按钮的圆角矩形。
  Widget _buildButton({
    required bool isHovered,
    required Color hoverColor,
    required Color iconColor,
    required IconData icon,
    required ShapeBorder border,
    required Function(bool) onHover,
    required VoidCallback? onTap,
  }) {
    return MouseRegion(
      onEnter: (_) => onHover(true),
      onExit: (_) => onHover(false),
      child: SizedBox(
        width: widget.size,
        height: widget.size,
        child: InkWell(
          hoverColor: hoverColor,
          customBorder: border,
          mouseCursor: SystemMouseCursors.basic,
          onTap: onTap,
          child: Icon(
            icon,
            size: 14,
            color: isHovered && widget.hoveredIconColor != null ? widget.hoveredIconColor : iconColor,
          ),
        ),
      ),
    );
  }
}
