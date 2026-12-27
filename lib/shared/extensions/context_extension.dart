// ignore_for_file: implementation_imports, invalid_use_of_internal_member

import 'package:clipshare/shared/constants/ui_constants.dart';
import 'package:clipshare/shared/utils/main_window_holder.dart';
import 'package:flutter/src/foundation/_features.dart' show isWindowingEnabled;
import 'package:flutter/src/widgets/_window.dart' as fw;
import 'package:material_ui/material_ui.dart';
import 'package:nativeapi_flutter/nativeapi_flutter.dart' show WindowId;
import 'package:nativeapi_flutter/windowing.dart';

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

  /// 当前上下文所属弹窗窗口的原生控制器；主窗口返回 null。
  ///
  /// 主窗口同样由 Dart 创建并处于 `WindowScope` 之下，因此不能仅按
  /// `WindowScope` 是否存在区分子窗口，需与启动期创建的主窗口控制器比对实例。
  ///
  /// 未开启 windowing（如 widget 测试、未启用该特性的平台）时 `WindowScope` 查询会直接抛错，
  /// 先按没有弹窗窗口处理。
  fw.BaseWindowController? get popupWindowController {
    if (!isWindowingEnabled) {
      return null;
    }
    final controller = fw.WindowScope.maybeOf(this);
    if (controller == null || identical(controller, MainWindowHolder.controller)) {
      return null;
    }
    return controller;
  }

  /// 当前上下文所属弹窗窗口的 id；主窗口返回 null。
  ///
  /// 弹窗与主窗口共享同一个 ProviderScope，按该 id 区分 family provider 才能让各窗口的页面状态互不串扰。
  WindowId? get popupWindowId {
    final controller = popupWindowController;
    if (controller == null) {
      return null;
    }
    return nativeWindowOf(controller)?.id;
  }

  ///判定是否是主窗口
  bool get isMainWindow => popupWindowController == null;
}
