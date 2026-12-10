import 'package:clipshare/shared/constants/ui_constants.dart';
import 'package:material_ui/material_ui.dart';

extension ContextExtension on BuildContext {
  /// 当前 MediaQuery 数据。
  MediaQueryData get media => MediaQuery.of(this);

  /// 屏幕宽度。
  double get screenWidth => media.size.width;

  /// 屏幕高度。
  double get screenHeight => media.size.height;

  /// 是否横屏。
  bool get isLandscape => media.orientation == Orientation.landscape;

  /// 是否为紧凑（小）屏幕。
  bool get isCompactScreen => media.size.width <= smallScreenWidth;

  /// 小屏悬浮底部导航占用的内容底部留白（含系统底部安全区）。
  double get compactNavContentInset => compactBottomNavInset + media.padding.bottom;

  /// 当前主题数据。
  ThemeData get currentTheme => Theme.of(this);

  /// 当前主题的排版。
  TextTheme get textTheme => currentTheme.textTheme;

  /// 当前主题配色。
  ColorScheme get colorScheme => currentTheme.colorScheme;

  /// 当前主题的页面底色。
  Color get scaffoldBackgroundColor => currentTheme.scaffoldBackgroundColor;

  /// 系统亮度。
  Brightness get platformBrightness => media.platformBrightness;

  /// 系统是否处于深色模式。
  bool get isPlatformDarkMode => platformBrightness == Brightness.dark;

  /// 当前主题是否为深色。
  bool get isDarkMode => Theme.of(this).brightness == Brightness.dark;

  ///当前主题默认文本样式
  TextStyle get defaultTextStyle => DefaultTextStyle.of(this).style;
}
