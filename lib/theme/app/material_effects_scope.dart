import 'package:clipshare/core/settings/material/material_effects_settings.dart';
import 'package:clipshare/shared/extensions/context_extension.dart';
import 'package:clipshare_ui/clipshare_ui.dart';
import 'package:material_ui/material_ui.dart';

/// 把持久化的材质效果偏好写入当前主题的 CMaterialConfig 扩展。
///
/// 必须位于 ThemeSwitchingArea 的主题层内部，才能覆盖主题模式切换时重建的主题数据。
class AppMaterialEffectsScope extends StatelessWidget {
  /// 当前生效的材质效果偏好。
  final MaterialEffectsSettings settings;

  final Widget child;

  const AppMaterialEffectsScope({
    super.key,
    required this.settings,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    final baseTheme = context.currentTheme;
    final material = context.cMaterial;
    // 主题中的其它扩展原样保留，只替换材质效果开关。
    final extensions = [
      for (final extension in baseTheme.extensions.values)
        if (extension is! CMaterialConfig) extension,
      material.copyWith(
        useBlur: settings.useBlur,
        useGradient: settings.useGradient,
      ),
    ];
    return Theme(
      data: baseTheme.copyWith(extensions: extensions),
      child: child,
    );
  }
}
