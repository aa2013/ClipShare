import Cocoa
import FlutterMacOS
import LaunchAtLogin
import desktop_multi_window
import window_manager
import desktop_drop
import irondash_engine_context
import super_native_extensions

class MainFlutterWindow: NSWindow {
  /// 启动阶段的首次排序是否已处理，保证只拦截一次。
  private var didHideAtLaunch = false

  override func awakeFromNib() {
    let flutterViewController = FlutterViewController()
    let windowFrame = self.frame
    self.contentViewController = flutterViewController
    self.setFrame(windowFrame, display: true)

    // Add FlutterMethodChannel platform code
    FlutterMethodChannel(
        name: "launch_at_startup", binaryMessenger: flutterViewController.engine.binaryMessenger
    ).setMethodCallHandler { (call: FlutterMethodCall, result: @escaping FlutterResult) in
      switch call.method {
      case "launchAtStartupIsEnabled":
        result(LaunchAtLogin.isEnabled)
      case "launchAtStartupSetEnabled":
        if let arguments = call.arguments as? [String: Any] {
            LaunchAtLogin.isEnabled = arguments["setEnabledValue"] as! Bool
        }
        result(nil)
      default:
        result(FlutterMethodNotImplemented)
      }
    }
    //
    FlutterMultiWindowPlugin.setOnWindowCreatedCallback { controller in
        // 多窗口引擎不会自动复用主窗口插件注册表，需要把子窗口依赖的原生插件补注册。
        WindowManagerPlugin.register(with: controller.registrar(forPlugin: "WindowManagerPlugin"))
        DesktopDropPlugin.register(with: controller.registrar(forPlugin: "DesktopDropPlugin"))
        IrondashEngineContextPlugin.register(with: controller.registrar(forPlugin: "IrondashEngineContextPlugin"))
        SuperNativeExtensionsPlugin.register(with: controller.registrar(forPlugin: "SuperNativeExtensionsPlugin"))
    }
    RegisterGeneratedPlugins(registry: flutterViewController)

    super.awakeFromNib()
  }

  override public func order(_ place: NSWindow.OrderingMode, relativeTo otherWin: Int) {
      super.order(place, relativeTo: otherWin)
      hideAtLaunchIfNeeded()
  }

  /// 启动时先隐藏主窗口，避免在 Dart 完成配置与“最小化启动”判定前闪现。
  private func hideAtLaunchIfNeeded() {
      if didHideAtLaunch {
          return
      }
      didHideAtLaunch = true
      setIsVisible(false)
  }
}
