import 'package:nativeapi_flutter/nativeapi_flutter.dart' show WindowId, WindowManager;

/// 安装原生 will-show 钩子的入口。
typedef WillShowHookSetter = void Function(void Function(WindowId)? hook);

/// 绕过 will-show 钩子执行平台原始显示操作的入口。
typedef WindowShowOriginalCaller = bool Function(WindowId windowId);

/// 单实例；主窗口显示前的启停全部经它收口。
final mainWindowShowGate = MainWindowShowGate();
/// 主窗口首次显示门控。
///
/// 引擎在首帧渲染完成后会自动显示主窗口，而启动配置尚未读取，最小化启动会先
/// 闪烁一下。安装 will-show 钩子把主窗口显示拦下，由启动流程决定何时显示。
class MainWindowShowGate {
  MainWindowShowGate({
    WillShowHookSetter? setWillShowHook,
    WindowShowOriginalCaller? callOriginalShow,
  }) : _setWillShowHook = setWillShowHook ?? _defaultSetWillShowHook,
       _callOriginalShow = callOriginalShow ?? _defaultCallOriginalShow;


  final WillShowHookSetter _setWillShowHook;
  final WindowShowOriginalCaller _callOriginalShow;

  WindowId? _mainWindowId;
  bool _active = false;

  /// 安装 will-show 钩子并指定需要拦截首次显示的主窗口。
  ///
  /// 重复安装或未取得主窗口句柄时忽略。
  void install(WindowId? mainWindowId) {
    if (mainWindowId == null || _active) {
      return;
    }
    _mainWindowId = mainWindowId;
    _active = true;
    _setWillShowHook(_handleWillShow);
  }

  /// 解除首显拦截；可重复调用。
  ///
  /// 主窗口 id 保留用于识别解除后才送达的拦截回调，避免被误放行。
  void release() {
    if (!_active) {
      return;
    }
    _active = false;
    _setWillShowHook(null);
  }

  /// will-show 钩子回调。
  ///
  /// 主窗口的显示统一由显式 showApp/hideApp 决定，钩子拦截到的显示（包括
  /// 解除后才送达的回调）一律不放行；其他窗口被拦截的显示需要补发，否则会
  /// 一直保持不可见。
  void _handleWillShow(WindowId windowId) {
    if (windowId == _mainWindowId) {
      return;
    }
    _callOriginalShow(windowId);
  }

  static void _defaultSetWillShowHook(void Function(WindowId)? hook) {
    WindowManager.instance.setWillShowHook(hook);
  }

  static bool _defaultCallOriginalShow(WindowId windowId) {
    return WindowManager.instance.callOriginalShow(windowId);
  }
}
