// ignore_for_file: implementation_imports, invalid_use_of_internal_member

import 'package:flutter/src/widgets/_window.dart' as fw;

/// 进程级主窗口控制器持有者。
///
/// 桌面端主窗口由 `main()` 在 `runWidget` 之前创建，此时没有 `BuildContext`
/// 可取 `ref`，因此用顶层变量持有。主窗口与弹窗同处 `WindowScope` 之下，
/// 窗口身份判定需要按实例区分二者，见 `ContextExtension.popupWindowController`。
///
/// 归属 `shared` 而非 `core`：该值同时被 `core` 的窗口服务与 `shared` 的
/// context 扩展读取，分层依赖不允许 `shared` 反向依赖 `core`。
class MainWindowHolder {
  MainWindowHolder._();

  /// 已创建的主窗口控制器；未创建（移动端或启动失败）时为 null。
  static fw.WindowController? controller;

  /// 系统关闭请求的处理入口，由 `WindowNotifier` 在初始化时注册。
  ///
  /// 未注册时不执行任何动作，也不销毁窗口，避免启动期关闭请求丢失窗口。
  static void Function()? onCloseRequested;
}

/// 主窗口关闭策略：仅收敛为隐藏，不销毁窗口。
///
/// 窗口销毁由退出流程显式调用 `WindowController.destroy` 完成；关闭按钮、
/// Cmd+W 等系统关闭路径若走默认实现会销毁窗口并连带停止引擎渲染。
class MainWindowDelegate extends fw.WindowControllerDelegate {
  @override
  void onWindowCloseRequested(fw.WindowController controller) {
    MainWindowHolder.onCloseRequested?.call();
  }
}
