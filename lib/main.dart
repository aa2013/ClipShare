// ignore_for_file: implementation_imports, invalid_use_of_internal_member

import 'dart:async';

import 'package:clipshare/app.dart';
import 'package:clipshare/core/constants/app_constants.dart';
import 'package:clipshare/core/constants/platform_constants.dart';
import 'package:clipshare/core/platform/desktop/window/main_window_provider.dart';
import 'package:clipshare/core/settings/app_paths/custom_path_resolver.dart';
import 'package:clipshare/shared/utils/log.dart';
import 'package:clipshare/shared/utils/windows_injector.dart';
import 'package:clipshare/shared/widgets/base/startup_error_view.dart';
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
      // 直接构造即注册为全局绑定实例，等价于 WidgetsFlutterBinding.ensureInitialized()。
      ClipShareWidgetsFlutterBinding();
      Window? mainWindow;
      try {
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
      } catch (err, stack) {
        _showStartupError(err, stack, mainWindow);
      }
    },
    (err, stack) {
      // 全局异常捕获
      logger.error('global-error', err, stack);
    },
  );
}

/// 启动初始化失败时记录日志并展示错误页；桌面端先显示可能仍处于隐藏状态的主窗口。
void _showStartupError(Object err, StackTrace stack, Window? mainWindow) {
  logger.error('startup-error', err, stack);
  if (isDesktop) {
    var window = mainWindow;
    if (window == null) {
      try {
        window = _resolveMainWindow();
      } catch (resolveErr, resolveStack) {
        logger.error('startup-error', resolveErr, resolveStack);
      }
    }
    window?.show();
    window?.focus();
  }
  runApp(StartupErrorApp(error: err, stackTrace: stack));
}

/// 桌面端保持帧调度的绑定。
///
/// 桌面引擎在全部窗口不可见时把生命周期推为 hidden（Windows 由
/// WindowsLifecycleManager 汇总所有窗口可见性得出），默认实现随之关闭
/// 全应用帧生产。弹窗与主窗口共用同一引擎和调度器，主窗口隐藏会连带
/// 常驻弹窗无法渲染与交互；桌面端将停帧类状态按失活处理，移动端维持原语义。
class ClipShareWidgetsFlutterBinding extends WidgetsFlutterBinding {
  @override
  void handleAppLifecycleStateChanged(AppLifecycleState state) {
    var effective = state;
    if (isDesktop && (state == .hidden || state == .paused || state == .detached)) {
      effective = .inactive;
    }
    super.handleAppLifecycleStateChanged(effective);
  }

  /// Android 由服务在无 Activity 的后台拉起引擎时生命周期为 detached，
  /// 普通帧调度会被停帧状态吞掉；将此时的重绘请求转为强制帧，保证异步启动链路能够推进。
  @override
  void scheduleFrame() {
    if (isAndroid && lifecycleState == .detached) {
      scheduleForcedFrame();
      return;
    }
    super.scheduleFrame();
  }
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
