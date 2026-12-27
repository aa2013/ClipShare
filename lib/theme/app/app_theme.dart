import 'package:clipshare/core/constants/platform_constants.dart';
import 'package:clipshare/shared/constants/ui_constants.dart';
import 'package:clipshare_ui/clipshare_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pinput/pinput.dart';

part 'app_theme_light.dart';

part 'app_theme_dark.dart';

/// Windows 平台主题统一字体：系统自带微软雅黑，避免 CTheme 默认字体回退到
/// Segoe UI 后中文观感变化。todo 应该跟随语言和配置变化（自定义字体？）
const _windowsFontFamily = 'Microsoft YaHei';

/// CTheme 公共配置：Windows 强制微软雅黑，并提高浮层/气泡 glassBg 不透明度以保障 Tooltip 可读性。
final _themeConfig = CThemeConfig.standard.copyWith(
  fontFamily: isWindows ? _windowsFontFamily : null,
  lightColors: AppColors.light.copyWith(
    glassBg: const Color(0xE0F7FAFD),
  ),
  darkColors: AppColors.dark.copyWith(
    glassBg: const Color(0xE0161E26),
  ),
);

/// Material 原生 Tooltip 样式与高不透明度 CTooltip 保持一致。
TooltipThemeData _buildTooltipTheme(AppColors colors, CShadows shadows) {
  return TooltipThemeData(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
    textStyle: TextStyle(
      fontSize: 12,
      color: colors.ink,
      height: 1.35,
    ),
    decoration: BoxDecoration(
      color: colors.glassBg,
      borderRadius: CRadii.standard.borderMd,
      border: Border.all(
        color: colors.line.withValues(alpha: 0.7),
      ),
      boxShadow: shadows.pop,
    ),
  );
}

/// 主窗口页面过渡：新页自右侧整页线性滑入，返回时整页线性滑出，被覆盖页保持不动。
class AppPageTransitionsBuilder extends PageTransitionsBuilder {
  const AppPageTransitionsBuilder();

  /// 页面过渡时长，取主题动效 token。
  @override
  Duration get transitionDuration => CMotion.standard.page;

  @override
  Duration get reverseTransitionDuration => CMotion.standard.page;

  /// 页面进入/退出均按自身动画线性整屏位移，位移距离取当前页宽度。
  ///
  /// 页面外层自带 mesh 铺底并开启预模糊背景采样：过渡期间滑动的新页完全不透明，
  /// 完整遮住下层旧页，页内玻璃卡片直接采样预烘焙背景。
  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    final enter = animation.drive(CurveTween(curve: Curves.linear));
    return AnimatedBuilder(
      animation: enter,
      child: child,
      builder: (context, child) {
        final width = MediaQuery.sizeOf(context).width;
        final dx = (1 - enter.value) * width;
        return Transform.translate(
          offset: Offset(dx, 0),
          child: CMeshBackground(
            child: CGlassMeshBackdrop(child: child ?? const SizedBox.shrink()),
          ),
        );
      },
    );
  }
}

/// 主窗口全平台统一的页面过渡；弹窗窗口及叠加页走自定义过渡，不受此配置影响。
const _pageTransitionsTheme = PageTransitionsTheme(
  builders: {
    TargetPlatform.android: AppPageTransitionsBuilder(),
    TargetPlatform.iOS: AppPageTransitionsBuilder(),
    TargetPlatform.macOS: AppPageTransitionsBuilder(),
    TargetPlatform.windows: AppPageTransitionsBuilder(),
    TargetPlatform.linux: AppPageTransitionsBuilder(),
    TargetPlatform.fuchsia: AppPageTransitionsBuilder(),
  },
);

final _baseNoneBorderInputDecoration = InputDecoration(
  isDense: true,
  filled: true,
  hoverColor: Colors.transparent,
  border: OutlineInputBorder(
    borderRadius: BorderRadius.circular(8), // 8px 圆角
    borderSide: BorderSide.none, // 无边框线
  ),
  enabledBorder: OutlineInputBorder(
    borderRadius: BorderRadius.circular(8),
    borderSide: BorderSide.none,
  ),
  focusedBorder: OutlineInputBorder(
    borderRadius: BorderRadius.circular(8),
    borderSide: BorderSide.none,
  ),
);
