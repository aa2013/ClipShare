# nativeapi 迁移调研

> 调研日期：2026-12-01
> 目标基线：nativeapi / nativeapi_flutter **0.6.2**（Flutter 3.50 / Dart 3.14）
> 迁移策略：**直接使用 native API，不使用 legacy 兼容层**
> 调研范围：`tray_manager`、`window_manager`、`hotkey_manager`、`screen_retriever`、`launch_at_startup`、`desktop_multi_window`，以及 nativeapi 的多窗口能力
> 调研方式：只读分析 + pub.dev 包内容核对。3.47 / 0.5.10 线做过 Windows 构建与 FFI 冒烟（作为可行性旁证）；3.50 / 0.6.2 线未在本机构建
> 说明：最终实施前会把本地与 CI 升级到 3.50+，本文不再绑定具体 Flutter 版本

## 一、总体结论

1. **可行。** 目标版本：nativeapi / nativeapi_flutter **0.6.2**、tray_manager **0.9.1**、window_manager **0.7.1**、hotkey_manager **0.4.1**、screen_retriever **0.4.1**。

2. **迁移直接面向 native API。**
   tray_manager / window_manager 不再 import `legacy.dart`；legacy 只是“先升版本、后迁移”的过渡态和回滚手段，不是目标写法。
   唯一例外是 hotkey_manager：它的 `legacy.dart` 只是导出文件名，`HotKey` / `HotKeyManager` 没有弃用标记，底层已经是 nativeapi，迁移时保持不动。

3. **多窗口可行，但不是 `desktop_multi_window` 的 drop-in 替代。**
   Flutter windowing + nativeapi 是单引擎、单 isolate、多 view；在 3.50 仍是 experimental/internal，需要应用在 binding 启动前手动设 `isWindowingEnabled = true`。多窗口单独阶段做。

4. **前置条件是升 SDK。**
   Flutter 3.50 / Dart 3.14；CI、`pubspec.yaml`、`tools/clipshare_dependency_lint` 都要同步。

5. **主要收益**：去掉全局单例与“当前窗口”语义，拿到窗口对象；托盘/窗口事件模型统一；为多窗口打基础；如果走 windowing，可删掉约 1000 行跨窗口 IPC。

6. **主要风险**：windowing 实验性、单 isolate 的错误影响面、事件监听句柄的生命周期、macOS 13+ 开机启动限制、移动端 native 构建体积。

## 二、版本矩阵与前提

| 包 | 目标版本 | 角色 | 迁移动作 |
|---|---|---|---|
| nativeapi | **0.6.2** | C ABI 的 Dart 绑定 | 由插件传递引入；直接用 `Display` / `LaunchAtLogin` / `windowing` 时显式依赖 |
| nativeapi_flutter | **0.6.2** | Flutter 集成（`ImageAsset`、拖拽区域、windowing 桥） | 同上 |
| tray_manager | **0.9.1** | 导出 `TrayIcon` / `Menu` / `MenuItem` | 重写 `tray_provider.dart` |
| window_manager | **0.7.1** | 导出 `Window` / `WindowManager` / 窗口事件 | 重写窗口相关调用 |
| hotkey_manager | **0.4.1** | `HotKey` / `HotKeyManager` | 保持 |
| screen_retriever | **0.4.1** | 导出 `DisplayManager` / `Display` | 可选；弹窗定位直接用 |
| launch_at_startup | 0.5.1 | 开机启动 | 保留 |
| desktop_multi_window | 0.2.1 | 多引擎子窗口 | 多窗口阶段移除 |

约束与 breaking：

- 0.9.1 / 0.7.1 / 0.4.1 / 0.4.1 均声明 `sdk: ^3.14.0`、`flutter: ">=3.50.0"`，并依赖 nativeapi / nativeapi_flutter 0.6.2。
- 项目当前 `pubspec.yaml` 是 `sdk: '>=3.10.0 <4.0.0'`；CI 仍固定 Flutter 3.41.9。迁移前先升级。
- window_manager 0.7.0 / hotkey_manager 0.4.0 的 widgets 改用 `package:material_ui`。项目使用自绘标题栏，不依赖这些 widgets，影响小，但会引入 `material_ui` 依赖。
- nativeapi 0.6.2 给 `ApplicationEvent` / `ViewEvent` / `WindowEvent` 增加了新事件，对穷举 `switch` 是 breaking。只有直接使用 nativeapi 事件类型时才需要补分支。
- nativeapi 0.6.0 把 `runNativeApp()` 移到 `package:nativeapi/standalone.dart`，且 Dart 3.14 移除了它依赖的 VM API，无法编译。Flutter app 不使用它，无影响。
- 3.47 / 0.5.10 线不是目标。新 API 形状与 0.6.2 基本一致（0.6.x 主要补事件与属性），按 0.6.2 写的迁移代码不会白做。

## 三、迁移原则：不用 legacy

- tray_manager / window_manager 的 legacy 类带 `@Deprecated`，官方明确会在后续版本移除。用 legacy 等于把同一次迁移推迟到以后再做一遍。
- legacy 的“当前窗口”寻址、全局单例、空图标 / `id` 参数等，都是新架构里的负资产，多窗口场景尤其明显。
- 目标 import：
  - `package:tray_manager/tray_manager.dart`（导出 nativeapi 的 `TrayIcon` / `Menu` / `MenuItem`）
  - `package:window_manager/window_manager.dart`（导出 `Window` / `WindowManager` / 事件；`windowing.dart` 再导出窗口桥）
  - `package:hotkey_manager/hotkey_manager.dart`（保持）
  - `package:screen_retriever/screen_retriever.dart`（可选）
- legacy 只用于：先升版本但还没重写的中间态、行为对照、灰度回滚。

## 四、逐项迁移

### 4.1 tray_manager 0.9.1

新模型是 `TrayIcon` 实例 + `Menu` / `MenuItem` 对象 + 监听器，不再有 `trayManager` 单例和 `TrayListener` mixin。

| 当前用法 | 目标写法 |
|---|---|
| `trayManager.addListener(this)` + `TrayListener` | `final tray = TrayIcon.create()` + `tray.addListener((TrayIconEvent e) {...})`，保存 `ListenerId` |
| `setIcon(id: isLinux ? appName : null, path)` | `TrayIcon.createWithIdentifier(appName)`（仅 Linux 需要显式 ID）；`tray.icon = ImageAsset.fromAsset(path)` |
| `setIcon('')` 清空做闪烁 | `tray.setVisible(false/true)`，或切换正常/警告两个 icon |
| `setToolTip` / `setTitle` | `tray.setTooltip(...)` / `tray.setTitle(...)` |
| `Menu(items: [MenuItem(key:, label:)])` + `setContextMenu` | `Menu.create()` + `MenuItem.createWithLabelAndType(label, type)` + 每项 `item.addListener(...)` + `menu.addItem(item)` + `tray.setContextMenu(menu)` |
| `onTrayMenuItemClick` | 每个 `MenuItem` 自己的 `MenuItemClickedEvent` |
| `popUpContextMenu()` | `tray.openContextMenu()` |
| `removeListener` / `destroy` | `tray.removeListener(id)` + 显式 `menu` / `item` / `tray.dispose()` |

示意代码：

```dart
final tray = TrayIcon.createWithIdentifier(appName); // Linux 显式 ID；其他平台可用 create()
if (tray == null) {
  throw StateError('tray unavailable');
}
tray.icon = ImageAsset.fromAsset(iconPath);
tray.setTooltip(toolTip);
tray.setTitle(appName);

final menu = Menu.create()!;
final showItem = MenuItem.createWithLabelAndType(l10n.showMainWindow, MenuItemType.normal)!;
final showListener = showItem.addListener((event) {
  if (event is MenuItemClickedEvent) {
    // 显示主窗口
  }
});
menu.addItem(showItem);

final separator = MenuItem.createWithLabelAndType('', MenuItemType.separator)!;
menu.addItem(separator);

final exitItem = MenuItem.createWithLabelAndType(l10n.exit, MenuItemType.normal)!;
final exitListener = exitItem.addListener((event) {
  if (event is MenuItemClickedEvent) {
    // 退出
  }
});
menu.addItem(exitItem);

tray.setContextMenu(menu);
tray.setContextMenuTrigger(ContextMenuTrigger.rightClicked);
tray.setVisible(true);
```

需要处理的细节：

- `TrayIcon.create` / `MenuItem.create...` 都可能返回 null，必须显式处理。
- 保存每个 `ListenerId`，在 dispose 时逐个 `removeListener`；`MenuItem` / `Menu` / `TrayIcon` 都要 `dispose`。
- `icon` 接收 nativeapi 的 `Image`；assets 路径用 `ImageAsset.fromAsset`。
- macOS 模板图标用 `isIconTemplate`；图标大小 / 位置用 `iconSize` / `iconPosition`。
- `setIcon` 不再有 `id` 参数；空字符串或加载不到的路径会抛 `ArgumentError`，闪烁逻辑必须改用 `setVisible` 或真实图标切换。
- Linux 的 `setTooltip` 现在真正生效；`setTitle` 的旧变通可以保留，也可以简化。
- 新 API 原生支持双击事件，现有手写单双击判断可以后续简化，不是迁移必需。
- 托盘菜单的点击回调从 mixin 变成对象级监听，需要把 `TrayNotifier` 的菜单动作改成闭包或独立 handler。

影响文件：`lib/core/platform/desktop/tray/tray_provider.dart`（约 12 处调用，属于实质重写）。

### 4.2 window_manager 0.7.1

新模型是 `Window` 对象。主窗口用 `WindowManager.instance.getCurrent()`；多窗口用 `get(id)` / `getAll()`，或 windowing 下 `RegularWindowController.nativeWindow`。

| 当前用法 | 目标写法 |
|---|---|
| `windowManager.show/hide/focus/close` | `final w = WindowManager.instance.getCurrent()` + `w.show()/hide()/focus()/close()` |
| `WindowListener` + `onWindowClose` / `onWindowResized` | `WindowManager.instance.addListener((WindowEvent e) {...})` 或 `w.addListener(...)`，保存 `ListenerId` |
| `setPreventClose(true)` | 监听 `WindowCloseRequestedEvent`，调用 `event.request.cancel()` |
| `waitUntilReadyToShow(options, callback)` | 启动时 `getCurrent()` 可能为 null；等 `WindowCreatedEvent` 或重试，再 `show()` / `focus()` / `setSize()` / 定位 |
| `setSkipTaskbar` | `w.isVisibleInTaskbar = !skip`；macOS 还需 `Application.instance.setDockIconVisible(...)` |
| `getDevicePixelRatio()` | `Display.scaleFactor` 或 `WindowScaleFactorChangedEvent`；不再依赖全局 DPR |
| `getSize()` / `setSize` | `w.size` / `w.contentSize` / `w.setSize(...)` |
| `getBounds()` / `setBounds` | `w.bounds` / `w.bounds = ...` / `w.contentBounds = ...` / `w.position = ...` / `w.setSize(...)` |
| `startDragging` | `w.startDragging()` |
| `maximize` / `minimize` / `unmaximize` / `restore` | `w.maximize()` / `w.minimize()` / `w.unmaximize()` / `w.restore()` |
| `isMaximized` / `isMinimized` / `isResizable` / `isMinimizable` / `isMaximizable` / `isClosable` / `isAlwaysOnTop` | 同名属性：`w.isMaximized` 等 |
| `setAlwaysOnTop` / `setResizable` / `setClosable` 等 | 属性赋值：`w.isAlwaysOnTop = ...`、`w.isResizable = ...` 等 |

关闭拦截示意：

```dart
final listenerId = window.addListener((event) {
  if (event is WindowCloseRequestedEvent) {
    // 保持当前行为：阻止真正关闭，改为隐藏
    event.request.cancel();
    window.hide();
  }
});
```

启动就绪：

- 新 API 没有 `ensureInitialized()` / `waitUntilReadyToShow()` 的同名等价物，nativeapi 由 native assets 加载，`WindowManager` 是 const 单例。
- 隐藏启动阶段 `getCurrent()` 可能返回 null。建议在 `WindowManager.instance.addListener` 里等 `WindowCreatedEvent`，或轮询 `getCurrent()` 直到非空，再设置尺寸/位置/居中并 `show()` / `focus()`。
- legacy 的 `waitUntilReadyToShow` 还顺带处理了标题栏样式、全屏/最大化/最小化复位、最小/最大尺寸、置顶、跳过任务栏等；迁移时只重新实现项目真正需要的部分，不要照抄整段。

三处设计变化：

1. **全局单例 → 窗口对象。** `window_control_provider.dart`、`app_title_layout.dart` 现在直接调 `windowManager`，迁移后必须知道“自己是哪个窗口”。主窗口用 `getCurrent()`；弹窗在 windowing 下用 `RegularWindowController.nativeWindow`；多窗口场景不要用 `getCurrent()`。
2. **关闭拦截。** 从 `setPreventClose(bool)` 变成长期持有 listener，在 `WindowCloseRequestedEvent` 里 `request.cancel()`。listener 的生命周期必须和窗口 / Provider 对齐。
3. **启动就绪。** 需要自己处理“窗口还没出现”的 null 状态。

其他：

- macOS 的 `setSkipTaskbar` 语义仍然是 `Window.isVisibleInTaskbar`，不会隐藏 Dock 图标；关闭窗口后隐藏 Dock 图标要用 `Application.instance.setDockIconVisible(false/true)`。
- 事件监听器要在 dispose 时 `removeListener`，否则窗口销毁后仍可能收到回调。
- 0.6.2 的 `WindowEvent` 新增了事件类型；如果使用穷举 `switch`，升级时要补分支。

影响文件：11 个，约 30 处调用：

- `lib/core/platform/desktop/window/window_provider.dart`
- `lib/core/platform/desktop/window/window_control_provider.dart`
- `lib/app_title_layout.dart`
- `lib/core/startup/app_startup_provider.dart`
- `lib/main.dart`
- `lib/core/platform/desktop/hotkey/hot_key_provider.dart`
- `lib/core/services/notify/notify_provider.dart`
- `lib/features/history/widgets/filter/history_filter.dart`
- `lib/features/settings/pages/level2/settings_preference_page.dart`
- `lib/features/splash/pages/splash_page.dart`
- `lib/core/platform/channels/multi_window/multi_window_channel_provider.dart`（多窗口阶段移除）

### 4.3 hotkey_manager 0.4.1

保持 `hotKeyManager` / `HotKey` 不变：

- `package:hotkey_manager/hotkey_manager.dart` 的内容就是 `export 'legacy.dart';`，`HotKey` / `HotKeyManager` 没有 `@Deprecated`，底层已经是 nativeapi。
- `register` / `unregister` / `unregisterAll`、`HotKeyScope.system`、`keyDownHandler` / `keyUpHandler` 都保留。
- Win+V 的注册表接管逻辑仍在项目侧，不受影响。
- `test/core/platform/desktop/hotkey/hot_key_provider_test.dart` 依赖 `HotKey` 模型，升级后继续运行确认。
- 0.4.0 的 breaking 只影响它的 widgets（改用 `material_ui`），项目只用 manager 和模型，不用 widget。

如果以后想完全绕过 hotkey_manager，可以用 `package:hotkey_manager/native.dart` 导出的 nativeapi `ShortcutManager`（`Shortcut` + accelerator 字符串），但那会迫使重写设置页、录键 UI 和 `toSystemHotKey`，当前不建议。

### 4.4 screen_retriever 0.4.1

项目当前没有直接 import `screen_retriever`，它只是 `window_manager` 的传递依赖；0.7.x 已不再依赖它。

如果后续恢复弹窗定位代码，直接使用 `DisplayManager`：

- `DisplayManager.instance.getCursorPosition()`
- `DisplayManager.instance.getPrimary()` / `getAll()`
- `Display.workArea`
- `Display.scaleFactor`

这比 `screenRetriever.getCursorScreenPoint()` 的全局 DPR 处理更适合多显示器和多窗口。

### 4.5 launch_at_startup

nativeapi 有 `LaunchAtLogin` API，但没有对应的 drop-in 插件包。差异：

- Windows：支持普通程序，也识别 MSIX / 打包应用，能力足够。
- Linux：写 XDG autostart `.desktop`，能力足够。
- **macOS：只支持 macOS 13+ 的 `SMAppService`，没有旧系统回退。** cnativeapi 只是弱链接让 10.15 能加载库，不代表功能可用。

项目 macOS 部署目标是 10.15，因此：

- 暂时保留 `launch_at_startup 0.5.1`；
- 或者做平台分支：macOS 13+ 用 nativeapi `LaunchAtLogin`，旧系统继续用旧插件；
- 不要把它和托盘 / 窗口迁移绑定。

### 4.6 clipboard（顺带发现）

nativeapi 0.6.2 的 `Clipboard` 已支持桌面剪贴板变更监听、RTF / 自定义格式、变更计数等。未来有机会把 `clipshare_clipboard_listener` 收敛到 nativeapi，但 Android / iOS 的剪贴板监听模型不同，不属于本次迁移范围。

## 五、多窗口

### 5.1 现状与前提

在当前 3.50 基线上：

- Flutter 的 windowing API 仍是 experimental / internal，nativeapi_flutter 0.6.2 的 `windowing.dart` 仍然 import `package:flutter/src/widgets/_window.dart` 等 internal 库。
- stable 不提供 `flutter config --enable-windowing`；应用需要在 `WidgetsFlutterBinding.ensureInitialized()` 之前手动设置 `isWindowingEnabled = true`（来自 `package:flutter/src/foundation/_features.dart`），并接受 internal import 的 lint 忽略。
- 可用组件：`runWidget`、`ViewCollection`、`RegularWindow`、`RegularWindowController`、`controller.nativeWindow`。
- 0.6.x 为多 view 补了 `View.requestUpdate()`、`View.beginUpdates()/endUpdates()`、`ViewResizedEvent`、`WindowScaleFactorChangedEvent`，Windows 上合并几何 / 可见性重绘，成熟度比 0.5.x 好，但定性仍是 experimental。
- 与 `desktop_multi_window` 不兼容，不能混用。

### 5.2 架构差异

| 维度 | desktop_multi_window | Flutter windowing + nativeapi |
|---|---|---|
| 引擎 / isolate | 每个窗口一个引擎、一个 isolate | 单引擎、单 isolate、多 view |
| 通信 | MethodChannel + JSON 参数 | 直接共享 Dart 对象 / Provider |
| 启动方式 | 子窗口入口 + `multi_window` 参数 | `runWidget` + `RegularWindow` / `ViewCollection` |
| 窗口对象 | `WindowController` | `RegularWindowController`，`controller.nativeWindow` 拿 nativeapi `Window` |
| 状态 | 各窗口独立 ProviderContainer | 共享同一进程状态，需要按窗口隔离 UI 状态 |

### 5.3 相对当前实现的具体优势

1. **删掉跨窗口状态同步层。**
   当前 `multi_window_channel_provider.dart` 有 19 个 IPC 方法，本质是在两个 isolate 之间手工同步数据：拉历史、设备、标签、来源，回写复制、置顶、删除、位置、尺寸，推送通知、配置、置顶状态。
   windowing 下共享 `ProviderContainer`，子窗口直接 `ref.watch`；主窗口数据变化自动传播，不需要 `notify` / `updateAllBaseData` / `updateConfig`。

2. **消除当前实现的具体缺陷。**
   - 主 isolate 调 `windowManager.hide()` 隐藏的是主窗口，现有代码不得不加 `hideChildWindow` 绕过。
   - `setFrame` 走物理像素、`showWindowFromHide` 走逻辑像素，存在两套坐标，需要手动乘 DPR。
   - `screenRetriever.getCursorScreenPoint()` 除的是 Flutter view 的 DPR，混合 DPI 多屏定位不准。
   - 窗口引用失效后要重置引用并重建窗口。
   - `_hideWindowIds`、`getAllSubWindowIds()`、点击外部监听的互相踩踏防护，都是多引擎架构的簿记成本。

3. **窗口寻址显式化。**
   `RegularWindowController.nativeWindow` 直接拿到该窗口的 `Window`，不需要“当前窗口”语义；弹窗标题栏按钮操作自己的窗口，不会误伤主窗口。

4. **启动与性能。**
   当前每个子窗口 = 新引擎 + 新 isolate + 新 ProviderContainer，等于重跑一遍启动链路（DB、服务、配置）。windowing 下新弹窗只是一个新 view，共享引擎的 shader、图片、字体缓存；Win+V 这类高频弹窗的首帧更快、内存更低。

5. **代码量。**
   可删除约 1000 行手写 IPC（channel provider 348 + method_call 215 + dispatch 89 + args model 144 + config provider/state 165 等），以及 `main.dart` 的 `multi_window` 分支占位。

6. **调试与热重载。**
   单 isolate 下 hot reload、DevTools 时间线、日志都覆盖所有窗口；多引擎子窗口通常需要单独 attach 或重启。

### 5.4 内存与 CPU

单引擎多 view 与多引擎多窗口的差异来自固定开销和缓存复用，不是“窗口内容”本身。

| 项目 | 多引擎 | 单引擎多 view |
|---|---|---|
| 每窗口 widget / render / layer 树 | 每窗口一份 | 每窗口一份（相同） |
| Dart VM / isolate 堆、框架绑定状态 | 每个引擎一份 | 一份 |
| UI / raster / IO 线程栈 | 每引擎 3~4 个线程 | 固定一组 |
| GPU 上下文 / 图形设备 | 每引擎一个（Windows 上独立 ANGLE / D3D11 设备） | 共享一个 |
| ImageCache（图片解码结果） | 每引擎独立，重复解码 | 全局共享 |
| 字体 / 字形缓存、shader / pipeline 缓存 | 每引擎独立 | 共享 |
| 原生 surface / swapchain | 每窗口都有 | 每窗口都有（相同） |

结论：

- **内存上单引擎是结构性优势。** 多引擎每新增一个窗口通常是十几到几十 MB 的增量；单引擎每新增一个 view 通常只有几 MB。窗口越多、图片/图标越多，差距越大。debug 模式下每个 isolate 还要各自 JIT，差距更大。
- **CPU 上单引擎省的是重复工作。** 引擎启动、框架初始化、图片解码、字体解析、shader 编译、独立 vsync 调度、线程切换，都只做一次。
- **单引擎的代价是并行度。** UI 线程和 raster 线程串行：一个窗口做重活会拖慢其他窗口；Dart 计算不能用多核；一次大 GC 会暂停所有窗口。多引擎下子 isolate 可以真并行，GC 也互不阻塞。
- **结论会反转的场景**：多个窗口同时高频动画 / 重 GPU；某个窗口持续做重 Dart 计算（视频转码、大文件解析）；窗口数量很多且需要独立故障隔离。对“少量轻量弹窗、开关频繁”的场景，单引擎的收益通常大于并行度损失。
- 上述量级是机制推导，不是实测值。具体数字依赖 Flutter 版本、渲染后端、窗口内容；测量时看 Windows 的 Private Bytes / Working Set / 线程数 / GPU 专用内存，macOS 的 `footprint`，并区分空闲与活跃状态。

### 5.5 窗口生命周期：还需要隐藏吗

旧实现“创建一次、之后隐藏”的根本原因是引擎重建太贵：新引擎 + isolate + ProviderContainer + 启动链路。

单引擎下销毁重建只剩：

- 原生窗口创建（OS 层，几 ms）；
- view 挂载 + 首帧 build/layout/paint/raster（共享缓存已热）。

也就是说，从“不可接受”变成了“几十毫秒级”。但建议仍然保留窗口常驻，理由不再是引擎成本，而是原生窗口创建带来的焦点、z-order、任务栏、DPI、置顶标志等平台边角，以及 Win+V 的秒开要求。

建议策略：

1. **窗口层常驻，不 destroy。**
   `RegularWindow` 保持在 `ViewCollection` 中，隐藏时用 `controller.nativeWindow.hide()`；显示时用 `nativeWindow.show()` / `showInactive()` + `focus()`，或 `controller.activate()`（Win32 下是 `ShowWindow(SW_RESTORE)`）。

2. **Flutter 内容层隐藏时卸载。**
   隐藏时把 `RegularWindow` 的 child 换成空 widget（view 仍保留），避免隐藏窗口继续被共享 `ref.watch` 驱动重建、继续跑 timer/animation。这是单引擎特有的新成本：多引擎时代子容器要主窗口显式 `notify` 才更新，不会后台重建。
   如果产品需要保留搜索词 / 滚动位置，则保持内容挂载，但必须显式暂停隐藏期间的订阅和动画（`TickerMode`、条件 `ref.watch`）。

3. **只有低频、重资源的窗口才 destroy。**
   例如大图预览、独立文档窗口。370×630 的历史弹窗隐藏只占几 MB，销毁省不了多少，反而重新引入窗口创建和平台边角。

4. **弹窗关闭按钮覆写为 hide。**
   `RegularWindowControllerDelegate.onWindowCloseRequested` 的默认实现是 `destroy()`；弹窗应覆写为 `hide()`，对应现在的 `setPreventClose` 语义。

5. **不要用 `windowManager.hide()` 隐藏子窗口。**
   统一用该窗口的 `nativeWindow` 对象。

### 5.6 迁移清单

1. `lib/main.dart`：桌面端改为 `runWidget` + `ViewCollection` / `RegularWindow`；在 binding 启动前设置 `isWindowingEnabled = true`；移动端保留 `runApp` 分支。
2. 每个窗口需要自己的 `MaterialApp` / `GoRouter` / Overlay / Localizations；主题、语言、设备、偏好等共享 Provider 直接复用。
3. 删除 `lib/core/platform/channels/multi_window/` 的 IPC 层（channel provider、method_call、dispatch、method/tag/config 枚举、args model、config provider/state），改为直接调用共享 Provider。
4. 恢复 `hot_key_provider.dart` 中被注释的子窗口逻辑：历史弹窗、文件发送弹窗、点击外部关闭、弹窗定位、失焦自动隐藏、置顶状态。
5. 用每个窗口的 `nativeWindow` 做置顶、显示/隐藏、位置/尺寸、焦点；不要用 legacy `windowManager.getCurrent()`。
6. 重新验证 `desktop_drop`、`super_drag_and_drop`、`desktop_click_outside`、`clipboard` 在多 view 下的行为。
7. 多显示器：用 `Display.workArea` / `Display.scaleFactor` / `getCursorPosition()`，不要再用全局 DPR。

### 5.7 风险

- Flutter 明确标注 windowing 是 experimental、internal，补丁版本也可能破坏；nativeapi_flutter 的桥接文件头也写了同样的警告。
- 需要 internal import 和 lint 忽略（`implementation_imports`、`invalid_use_of_internal_member`），建议集中封装，不要散落在业务代码。
- 单 isolate 把错误面和阻塞面集中：一个窗口的重活、异常、大 GC 会影响全部窗口。
- 共享状态后，弹窗的 UI 态（滚动位置、输入内容、pin）需要按 view 隔离（provider family 或 widget 本地状态）。
- 旧实现的多窗口本身处于半停用状态（`createWindow` 分支被注释、`main.dart` 只有占位、子窗口 UI 入口不存在），所以这不是“重写一个正在工作的功能”，而是在实现弹窗之前先选底座；现有 IPC 层是尚未接线的负资产。
- 运行时行为（点击外部、失焦自动隐藏、拖拽、Wayland、混合 DPI）尚未验证。

## 六、构建与 CI

| 平台 | 需要处理 |
|---|---|
| 通用 | Flutter 3.50 / Dart 3.14；所有 GitHub Actions 升级；`pubspec.yaml` 的 `environment.sdk` 改为 `^3.14.0`；`tools/clipshare_dependency_lint` 的 `analysis_server_plugin` / `analyzer` 依赖同步，否则插件会被分析服务器静默跳过（AGENTS.md 4.6） |
| Windows | native assets 编译 C++ core。3.47 / 0.5.10 线实测：`flutter build windows --debug` 通过，首次 C++ 编译约 219 秒，`cnativeapi.dll` 约 1.46 MB；3.50 / 0.6.2 线需重新实测 |
| Linux | nativeapi 需要 `gtk+-3.0`、`x11`、`xi`；CI 当前缺 `libxi-dev`，需要补。打包运行时库可能要加 `libXi.so.6`；`libayatana-*` 不再被 tray_manager 需要，但剪贴板插件可能还需要，先不要删 |
| macOS | 部署目标 10.15 与 nativeapi 最低要求一致；`LaunchAtLogin` 仅 macOS 13+，见 4.5 |
| Android / iOS | nativeapi core 支持编译；项目已有 NDK `28.0.13004108`、minSdk 24。桌面 API 在移动端不用，但 native lib 仍会参与构建，需实测 APK/IPA 体积和构建时间 |

其他：

- 3.47 / 0.5.10 线的 Windows 构建和 FFI 冒烟结果（`displays=2`、`tray=true`、`shortcut=true`、`launchAtLogin=true`）只作为可行性旁证，不代表 3.50 / 0.6.2 已验证。
- 不用 legacy 后不会再有 legacy 的弃用警告；windowing 的 internal import 仍需集中封装。
- native assets 在 3.50 已默认启用；CI 上确认没有关闭 `enable-native-assets`。
- 迁移阶段建议每步单独提交、可回滚；托盘 / 窗口 / 热键各做一次平台手工冒烟。

## 七、建议迁移顺序

1. **统一 SDK**：本地 / CI 升到 Flutter 3.50、Dart 3.14，更新 `pubspec.yaml` 与 analyzer 插件。
2. **托盘直接迁移**：`tray_manager 0.9.1`，按 `TrayIcon` / `Menu` / `MenuItem` 重写，处理图标闪烁与菜单监听。
3. **窗口直接迁移**：`window_manager 0.7.1`，按 `Window` 对象重写启动、显示/隐藏、关闭拦截、置顶、尺寸；补 macOS `setDockIconVisible`。
4. **热键与屏幕**：`hotkey_manager 0.4.1` 基本不动；`screen_retriever 0.4.1` 可选，弹窗定位直接用 `DisplayManager`。
5. **可选**：评估 `launch_at_startup` 是否做 macOS 13+ 分支。
6. **多窗口**：单独分支，基于 Flutter windowing + nativeapi 重做，不混入前五步，也不与 `desktop_multi_window` 混用。

## 八、风险与未验证项

- 0.6.2 线只做了 pub.dev 包内容核对，未在本机构建；tray / window / nativeapi 的实际编译与运行需要升级 SDK 后重新验证。
- 3.47 / 0.5.10 线只验证了 Windows 构建与 native FFI 加载；macOS / Linux / Android / iOS 未实机验证。
- 多窗口桥接此前只在 Flutter 3.47.8 下做过编译验证；3.50 / 0.6.2 的 windowing 运行时未验证。
- Flutter windowing 是 experimental / internal；官方明确不建议用于生产，补丁版本可能破坏。
- nativeapi 0.6.2 对 `ApplicationEvent` / `ViewEvent` / `WindowEvent` 新增事件，穷举 `switch` 需要补分支。
- 单 isolate 的错误与阻塞影响面更大；重计算需要保持异步，必要时评估是否真的要单引擎。
- `launch_at_startup` 的 macOS 旧系统兼容问题需要产品层面确认是否接受。
- nativeapi 在移动端会增加 native 构建时间与包体积，需要实测后再决定是否接受。
- 事件监听器、`TrayIcon` / `MenuItem` / `Menu` 的句柄生命周期需要逐项验证，尤其是热重启与窗口销毁场景。
