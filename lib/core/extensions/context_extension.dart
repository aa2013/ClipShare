import 'dart:async';

import 'package:animated_theme_switcher/animated_theme_switcher.dart';
import 'package:clipshare/core/constants/platform_constants.dart';
import 'package:clipshare/shared/extensions/context_extension.dart';
import 'package:clipshare/shared/utils/log.dart';
import 'package:clipshare/theme/app/app_theme.dart';
import 'package:device_info_plus/device_info_plus.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pinput/pinput.dart';

const _tag = 'SystemBarsStyle';
/// Android 开始支持 edge-to-edge（内容延伸到导航栏后方）的 SDK 版本。
const int _androidEdgeToEdgeSdkInt = 29;

/// 导航栏能否被内容覆盖的查询结果，整个应用生命周期内只查询一次。
Future<bool>? _navigationBarCoverable;

/// 最近一次应用系统栏样式时的亮度，回到前台重新应用时沿用。
Brightness? _latestSystemBarsBrightness;

/// 查询导航栏能否被应用内容覆盖；非 Android 恒为能，查询失败时按能处理。
Future<bool> _resolveNavigationBarCoverable() async {
  if (!isAndroid) {
    return true;
  }
  try {
    final androidInfo = await DeviceInfoPlugin().androidInfo;
    return androidInfo.version.sdkInt >= _androidEdgeToEdgeSdkInt;
  } catch (err, stack) {
    logger.error(_tag, err, stack);
    return true;
  }
}

/// 透明沉浸的系统栏样式：状态栏全透明，系统栏图标明暗随主题切换。
///
/// [coverNavigationBar] 为 false 表示内容无法延伸到导航栏后方（Android 10 以下），
/// 此时导航栏沿用主题底色，避免透明后露出窗口底色使导航键失去对比度。
/// 关闭两个对比度开关后，Android 10 及以上系统不再自行叠加半透明遮罩。
SystemUiOverlayStyle immersiveSystemUiOverlayStyle(
  Brightness brightness, {
  required bool coverNavigationBar,
}) {
  final isDark = brightness == Brightness.dark;
  final iconBrightness = isDark ? Brightness.light : Brightness.dark;
  return SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    // statusBarIconBrightness 仅 Android 生效，statusBarBrightness 仅 iOS 生效。
    statusBarIconBrightness: iconBrightness,
    statusBarBrightness: isDark ? Brightness.dark : Brightness.light,
    systemNavigationBarColor: coverNavigationBar
        ? Colors.transparent
        : (isDark ? darkThemeData.colorScheme.surfaceBright : lightThemeData.colorScheme.surface),
    systemNavigationBarIconBrightness: iconBrightness,
    systemStatusBarContrastEnforced: false,
    systemNavigationBarContrastEnforced: false,
  );
}

/// 按亮度应用透明沉浸的系统栏样式。
Future<void> applySystemUIOverlayStyle(Brightness brightness) async {
  _latestSystemBarsBrightness = brightness;
  final coverNavigationBar = await (_navigationBarCoverable ??= _resolveNavigationBarCoverable());
  SystemChrome.setSystemUIOverlayStyle(
    immersiveSystemUiOverlayStyle(brightness, coverNavigationBar: coverNavigationBar),
  );
}

/// 进入系统栏透明沉浸：让内容延伸到系统栏后方，并沿用最近一次的亮度恢复样式。
///
/// Activity 重建后引擎会恢复默认的系统栏布局与状态栏底色，因此启动与回到前台时都需要调用。
void enterImmersiveSystemBars() {
  if (isAndroid) {
    unawaited(SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge));
  }
  final brightness = _latestSystemBarsBrightness;
  if (brightness == null) {
    return;
  }
  unawaited(applySystemUIOverlayStyle(brightness));
}

/// 基于 [BuildContext] 的主题相关扩展。
extension ThemeContextExtension on BuildContext {
  /// 无边框输入框装饰，按当前明暗模式选择。
  InputDecoration get noneBorderInputDecoration => isDarkMode
      ? darkNoneBorderInputDecoration
      : lightNoneBorderInputDecoration;

  /// 验证码输入框（Pinput）主题，按当前明暗模式选择。
  PinTheme get pinInputTheme => isDarkMode ? darkPinTheme : lightPinTheme;

  /// 切换明暗主题并同步系统 UI 样式。
  void updateTheme(
    bool isDark, {
    VoidCallback? onAnimationFinish,
  }) {
    ThemeSwitcher.of(this).changeTheme(
      theme: isDark ? darkThemeData : lightThemeData,
      isReversed: false,
      onAnimationFinish: onAnimationFinish,
    );
    WidgetsBinding.instance.addPostFrameCallback((_) {
      unawaited(applySystemUIOverlayStyle(isDark ? Brightness.dark : Brightness.light));
    });
    //todo
    // final windowChannelService = Get.find<MultiWindowChannelService>();
    // //updateConfig 是异步 IPC，窗口引用陈旧时 reject，需 catchError 兜住（Bug1 同款）
    // windowChannelService.updateConfig(MultiWindowConfig.themeMode, themeMode.name).catchError((_) {});
  }
}
