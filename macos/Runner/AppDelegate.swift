import Cocoa
import FlutterMacOS

@main
class AppDelegate: FlutterAppDelegate {
  /// 应用唯一引擎：主窗口与全部弹窗都是该引擎上的独立 FlutterView。
  ///
  /// macOS 引擎只允许在没有任何 FlutterViewController 时启用多视图，
  /// 因此这里只创建引擎并运行 Dart，窗口全部由 Dart 侧建立。
  private(set) var engine: FlutterEngine?

  override func applicationDidFinishLaunching(_ notification: Notification) {
    // 无 view controller 运行需要 headless 许可，默认构造已具备。
    let engine = FlutterEngine(name: "clipshare", project: nil)
    RegisterGeneratedPlugins(registry: engine)
    engine.run(withEntrypoint: nil)
    self.engine = engine
  }

  override func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
    // 返回 false 表示所有窗口都关闭后也不要退出程序
    return false
  }

  override func applicationSupportsSecureRestorableState(_ app: NSApplication) -> Bool {
    return true
  }
}
