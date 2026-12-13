// ignore_for_file: implementation_imports, invalid_use_of_internal_member

import 'dart:async';

import 'package:clipshare/app.dart';
import 'package:clipshare/core/constants/app_constants.dart';
import 'package:clipshare/core/constants/platform_constants.dart';
import 'package:clipshare/core/platform/desktop/window/main_window_provider.dart';
import 'package:clipshare/core/settings/app_paths/custom_path_resolver.dart';
import 'package:clipshare/shared/utils/log.dart';
import 'package:clipshare/shared/utils/windows_injector.dart';
import 'package:flutter/src/foundation/_features.dart' show isWindowingEnabled;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nativeapi_flutter/nativeapi_flutter.dart';

Future<void> main(List<String> args) async {
  // 在 WidgetsFlutterBinding.ensureInitialized() 之前：stable 没有
  // `flutter config --enable-windowing`，所以由应用自己打开这个开关。
  isWindowingEnabled = true;
  await runZonedGuarded(
    () async {
      WidgetsFlutterBinding.ensureInitialized();
      Window? mainWindow;
      if (isDesktop) {
        mainWindow = _resolveMainWindow();
        if (isWindows) {
          //解决 windows 下 win + v 无法写入到输入框的问题
          WindowsInjector.instance.injectKeyData();
        }
      }
      //路径配置必须先于 runApp 完成，启动期的 appDb/appPaths 会同步读取该全局配置
      await initCustomPathConfig();
      runApp(
        ProviderScope(
          // 主窗口句柄启动时解析一次，注入容器共享
          overrides: [mainWindowProvider.overrideWithValue(mainWindow)],
          child: const ClipShareApp(),
        ),
      );
    },
    (err, stack) {
      // 全局异常捕获
      logger.error('global-error', err, stack);
    },
  );
}

/// 解析 runner 创建的主窗口。
///
/// 正常启动时主窗口是唯一窗口；热重启时弹窗可能仍存在且处于前台，
/// `getCurrent` 会返回弹窗，因此按窗口标题回退查找主窗口。
Window? _resolveMainWindow() {
  final current = WindowManager.instance.getCurrent();
  if (current?.title == appName) {
    return current;
  }
  for (final window in WindowManager.instance.getAll()) {
    if (window.title == appName) {
      return window;
    }
  }
  return current;
}
