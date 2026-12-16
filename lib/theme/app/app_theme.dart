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

/// CTheme 公共配置：Windows 强制微软雅黑，其他平台沿用 CTheme 默认字体。
final _themeConfig = CThemeConfig.standard.copyWith(
  fontFamily: isWindows ? _windowsFontFamily : null,
);

/// 主窗口页面过渡：新页自右侧滑入并淡入，旧页反向滑出并淡出。
///
/// 位移按固定逻辑像素计算，避免按屏宽百分比位移导致大/小屏观感不一致。
class AppPageTransitionsBuilder extends PageTransitionsBuilder {
  const AppPageTransitionsBuilder();

  /// 进入/退出时的水平位移距离（逻辑像素）。
  static const double _slideOffset = 40;

  /// 页面过渡时长，取主题动效 token。
  @override
  Duration get transitionDuration => CMotion.standard.page;

  @override
  Duration get reverseTransitionDuration => CMotion.standard.page;

  /// 进入动画与次动画（被新页覆盖）组合成对称的横移 + 淡入淡出。
  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    final curve = context.cMotion.ease;
    final enter = animation.drive(CurveTween(curve: curve));
    final exit = secondaryAnimation.drive(CurveTween(curve: curve));
    return AnimatedBuilder(
      animation: Listenable.merge([enter, exit]),
      child: child,
      builder: (context, child) {
        final enterValue = enter.value;
        final exitValue = exit.value;
        final opacity = (enterValue * (1 - exitValue)).clamp(0.0, 1.0);
        final dx = (1 - enterValue - exitValue) * _slideOffset;
        return Opacity(
          opacity: opacity,
          child: Transform.translate(offset: Offset(dx, 0), child: child),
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
