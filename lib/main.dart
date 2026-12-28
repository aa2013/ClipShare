// ignore_for_file: implementation_imports, invalid_use_of_internal_member

import 'dart:async';

import 'package:clipshare/app.dart';
import 'package:clipshare/core/constants/app_constants.dart';
import 'package:clipshare/core/constants/default_settings_constants.dart';
import 'package:clipshare/core/constants/platform_constants.dart';
import 'package:clipshare/core/platform/desktop/window/main_window_show_gate.dart';
import 'package:clipshare/core/platform/desktop/window/window_provider.dart';
import 'package:clipshare/core/settings/app_paths/custom_path_resolver.dart';
import 'package:clipshare/shared/utils/log.dart';
import 'package:clipshare/shared/utils/main_window_holder.dart';
import 'package:clipshare/shared/utils/windows_injector.dart';
import 'package:clipshare/shared/widgets/base/startup_error_view.dart';
import 'package:flutter/src/foundation/_features.dart' show isWindowingEnabled;
import 'package:flutter/src/widgets/_window.dart' as fw;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nativeapi_flutter/nativeapi_flutter.dart';
import 'package:nativeapi_flutter/windowing.dart';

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
        if (useRunnerMainWindow) {
          // 临时分支：主窗口由 runner 建立，这里只解析它的原生句柄。
          mainWindow = _resolveRunnerMainWindow();
        } else if (isDesktop) {
          // 桌面主窗口由 Dart 建立：macOS 引擎只允许在没有任何 FlutterViewController
          // 时启用多视图，弹窗共用同一引擎，故启动期不能存在原生窗口控制器。
          mainWindow = _createMainWindow();
          // 先于首帧挂上前置门控，拦截引擎首帧后的自动显示
          mainWindowShowGate.install(mainWindow?.id);
          if (isWindows) {
            //解决 windows 下 win + v 无法写入到输入框的问题
            WindowsInjector.instance.injectKeyData();
          }
        }
        //路径配置必须先于 runApp 完成，启动期的 appDb/appPaths 会同步读取该全局配置
        await initCustomPathConfig();
        final app = ProviderScope(
          // 主窗口句柄启动时创建一次，注入容器共享
          overrides: [mainWindowProvider.overrideWithValue(mainWindow)],
          child: _buildWindowRoot(const ClipShareApp()),
        );
        if (useRunnerMainWindow) {
          // 临时分支：根组件挂到 runner 的隐式视图上。
          runApp(app);
        } else if (isDesktop) {
          runWidget(app);
        } else {
          runApp(app);
        }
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

/// 把 [app] 挂到主窗口视图上；移动端没有独立窗口控制器，直接渲染。
///
/// 多视图下不存在隐式视图，`runApp` 会因取不到隐式视图而抛错，必须用 `runWidget`。
/// [fw.Window] 必须是根组件：它自带视图引导，而 `ViewAnchor` 的子组件需要依附
/// 外层视图渲染，在根位置没有外层视图可依附。
Widget _buildWindowRoot(Widget app) {
  final controller = MainWindowHolder.controller;
  if (!isDesktop || controller == null) {
    return app;
  }
  return fw.Window(controller: controller, child: app);
}

/// 解析 runner 建立的主窗口，供 [useRunnerMainWindow] 的临时分支使用。
///
/// 正常启动时主窗口是唯一窗口；热重启时弹窗可能仍存在且处于前台，
/// `getCurrent` 会返回弹窗，因此按窗口标题回退查找主窗口。
Window? _resolveRunnerMainWindow() {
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

/// 创建主窗口，显示时机由启动流程决定。
///
/// 窗口创建时引擎尚未首帧渲染，此时改动可见性会让 Metal 层在无有效尺寸的
/// 视图上建立渲染目标，因此这里只做尺寸与标题栏准备，显隐交给
/// `_initWindowsManager` 读配置后统一处理。
Window? _createMainWindow() {
  final controller = fw.WindowController(
    size: defaultWindowSize,
    title: appName,
    delegate: MainWindowDelegate(),
  );
  MainWindowHolder.controller = controller;
  final window = controller.nativeWindow;
  if (window == null) {
    logger.error('startup', 'main window handle not found');
    return null;
  }
  if (isUseCustomTitleBar) {
    window.titleBarStyle = TitleBarStyle.hidden;
  }
  return window;
}

/// 启动初始化失败时记录日志并展示错误页；桌面端先显示可能仍处于隐藏状态的主窗口。
void _showStartupError(Object err, StackTrace stack, Window? mainWindow) {
  logger.error('startup-error', err, stack);
  final errorApp = StartupErrorApp(error: err, stackTrace: stack);
  if (useRunnerMainWindow) {
    // 临时分支：主窗口由 runner 建立，错误页挂到 runner 的隐式视图上。
    mainWindow?.show();
    mainWindow?.focus();
    runApp(errorApp);
    return;
  }
  final controller = MainWindowHolder.controller;
  if (!isDesktop || controller == null) {
    runApp(errorApp);
    return;
  }
  final window = mainWindow;
  mainWindowShowGate.release();
  window?.show();
  window?.focus();
  runWidget(fw.Window(controller: controller, child: errorApp));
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
