import 'dart:async';

import 'package:clipshare/core/constants/app_constants.dart';
import 'package:clipshare/core/constants/platform_constants.dart';
import 'package:clipshare/core/platform/desktop/hotkey/hot_key_provider.dart';
import 'package:clipshare/core/platform/desktop/window/popup_window/popup_windows_provider.dart';
import 'package:clipshare/core/platform/desktop/window/window_provider.dart';
import 'package:clipshare/core/services/device/device_provider.dart';
import 'package:clipshare/core/services/device/events/device_lifecycle_event.dart';
import 'package:clipshare/core/settings/hotkey/hotkey_settings.dart';
import 'package:clipshare/core/settings/hotkey/hotkey_settings_provider.dart';
import 'package:clipshare/core/settings/preference/preference_settings_provider.dart';
import 'package:clipshare/l10n/l10n.dart';
import 'package:clipshare/l10n/l10n_provider.dart';
import 'package:clipshare/shared/constants/assets.dart';
import 'package:clipshare/shared/enums/tray/tray_menu_style.dart';
import 'package:clipshare/shared/extensions/keyboard_key_extension.dart';
import 'package:clipshare/shared/extensions/number_extension.dart';
import 'package:clipshare/shared/utils/hotkey_util.dart';
import 'package:clipshare/shared/utils/log.dart';
import 'package:nativeapi/nativeapi.dart' as native;
import 'package:nativeapi_flutter/nativeapi_flutter.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'tray_provider.g.dart';

/// 托盘闪烁空白帧使用的 1×1 透明 PNG
const _transparentTrayIconBase64 = 'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNgYGBgAAAABQABeqhXUAAAAABJRU5ErkJggg==';

/// 桌面端系统托盘服务。
@Riverpod(keepAlive: true)
class TrayNotifier extends _$TrayNotifier {
  static const tag = 'TrayNotifier';

  HotkeySettings get _hotKeySettings =>
      ref
          .read(hotkeySettingsProvider)
          .requireValue;

  WindowNotifier get _windowService => ref.read(windowProvider.notifier);

  DeviceState get _deviceState =>
      ref
          .read(deviceProvider)
          .requireValue;

  DeviceNotifier get _deviceNotifier => ref.read(deviceProvider.notifier);

  HotKeyNotifier get _hotKeyService => ref.read(hotKeyProvider.notifier);

  PopupWindows get _popupWindows => ref.read(popupWindowsProvider.notifier);

  /// 托盘菜单样式；偏好未加载完成时回退系统菜单。
  TrayMenuStyle get _style => _menuStyle ?? .system;

  /// 应用主题菜单样式仅 Windows 支持：Linux 托盘宿主摘掉系统菜单后
  /// 无法可靠触发应用菜单窗口，其余平台一律收敛为系统菜单。
  TrayMenuStyle _supportedStyle(TrayMenuStyle style) => isWindows ? style : .system;

  bool _initialized = false;
  bool _flashing = false;
  Timer? _tooltipTimer;
  StreamSubscription<DeviceLifecycleEvent>? _deviceLifecycleSubscription;

  TrayIcon? _trayIcon;
  ListenerId? _trayIconListenerId;
  Menu? _trayMenu;
  MenuItem? _showWindowItem;
  MenuItem? _exitAppItem;
  ListenerId? _showWindowItemListenerId;
  ListenerId? _exitAppItemListenerId;

  /// 当前托盘菜单样式；应用主题样式下不挂系统菜单，右键走弹窗菜单。
  TrayMenuStyle? _menuStyle;

  native.Image? _normalIcon;
  native.Image? _warningIcon;
  native.Image? _blankIcon;

  String get _warningIconPath {
    if (isWindows) {
      return logoWarnIcoPath;
    }
    return logoWarnPngPath;
  }

  String get _normalIconPath {
    if (isWindows) {
      return logoIcoPath;
    }
    return logoPngPath;
  }

  @override
  Future<void> build() async {
    ref.onDispose(_dispose);
    if (!isDesktop) {
      return;
    }
    await _init();
    ref.listen(
      hotkeySettingsProvider,
          (previous, next) {
        if (next.isLoading || next.hasError) {
          return;
        }
        updateTrayMenus(false);
      },
    );
    ref.listen(uiLocaleProvider, (previous, next) => updateTrayMenus(false));
  }

  /// 初始化托盘图标、设备生命周期监听与菜单
  Future<void> _init() async {
    if (_initialized) {
      return;
    }
    _initTrayIcon();
    _deviceLifecycleSubscription = _deviceNotifier.lifecycleEvents.listen(_watchDevAlive);
    // 菜单样式决定右键触发走系统菜单还是弹窗菜单，需在挂菜单前确定。
    _menuStyle = await _readMenuStyle();
    if (_menuStyle == .appTheme) {
      _popupWindows.prepareTrayMenu();
    }
    await updateTrayMenus();
    _watchMenuStyle();
    _initialized = true;
  }

  /// 读取托盘菜单样式偏好；读取失败或平台不支持时回退系统菜单。
  Future<TrayMenuStyle> _readMenuStyle() async {
    try {
      final preference = await ref.read(preferenceSettingsProvider.future);
      return _supportedStyle(preference.trayMenuStyle);
    } catch (err, stack) {
      logger.error(tag, err, stack);
      return TrayMenuStyle.system;
    }
  }

  /// 监听菜单样式偏好变化，热切换系统菜单与弹窗菜单。
  void _watchMenuStyle() {
    ref.listen(preferenceSettingsProvider, (previous, next) {
      if (next.isLoading || next.hasError) {
        return;
      }
      final style = _supportedStyle(next.requireValue.trayMenuStyle);
      if (style == _menuStyle) {
        return;
      }
      _menuStyle = style;
      // 切回系统样式时隐藏可能还开着的弹窗菜单并补挂系统菜单；
      // 切到应用主题样式时摘掉系统菜单，右键时按需创建弹窗。
      if (style == .system) {
        _popupWindows.hideByKind(.trayMenu);
        _applyTrayMenu();
      } else {
        _trayIcon?.setContextMenu(null);
        _popupWindows.prepareTrayMenu();
      }
    });
  }

  /// 创建托盘图标并加载全部图标资源；创建失败时仅记录日志，热键注册不受影响
  void _initTrayIcon() {
    TrayIcon? trayIcon;
    if (isLinux) {
      trayIcon = TrayIcon.createWithIdentifier(appName);
    } else {
      trayIcon = TrayIcon.create();
    }
    if (trayIcon == null) {
      logger.error(tag, 'create tray icon failed');
      return;
    }
    _trayIcon = trayIcon;
    _normalIcon = _loadTrayIcon(_normalIconPath);
    _warningIcon = _loadTrayIcon(_warningIconPath);
    _blankIcon = native.Image.fromBase64(_transparentTrayIconBase64);
    if (_blankIcon == null) {
      logger.error(tag, 'decode blank tray icon failed');
    }
    _initTrayMenu();
    trayIcon.setContextMenuTrigger(isLinux ? .clicked : .rightClicked);
    _resetIcon();
    _trayIconListenerId = trayIcon.addListener(_onTrayIconEvent);
    // Windows 上托盘图标创建后默认隐藏，必须显式显示
    trayIcon.setVisible(true);
  }

  /// 从 Flutter 资源加载托盘图标，失败时记录日志
  native.Image? _loadTrayIcon(String assetPath) {
    final icon = ImageAsset.fromAsset(assetPath);
    if (icon == null) {
      logger.error(tag, 'load tray icon failed: $assetPath');
    }
    return icon;
  }

  /// 创建固定结构的右键菜单；菜单只创建一次，后续仅更新文案
  void _initTrayMenu() {
    final menu = Menu.create();
    final showWindowItem = MenuItem.createWithLabelAndType('', .normal);
    final exitAppItem = MenuItem.createWithLabelAndType('', .normal);
    if (menu == null || showWindowItem == null || exitAppItem == null) {
      menu?.dispose();
      showWindowItem?.dispose();
      exitAppItem?.dispose();
      logger.error(tag, 'create tray menu failed');
      return;
    }
    _showWindowItemListenerId = showWindowItem.addListener(_onShowWindowItemClick);
    _exitAppItemListenerId = exitAppItem.addListener(_onExitAppItemClick);
    menu.addItem(showWindowItem);
    menu.addSeparator();
    menu.addItem(exitAppItem);
    _trayMenu = menu;
    _showWindowItem = showWindowItem;
    _exitAppItem = exitAppItem;
  }

  void _onShowWindowItemClick(MenuEvent event) {
    if (event is MenuItemClickedEvent) {
      showWindow();
    }
  }

  void _onExitAppItemClick(MenuEvent event) {
    if (event is MenuItemClickedEvent) {
      unawaited(exitApp());
    }
  }

  /// 双击托盘图标显示主窗口；Linux 的单击已被托盘宿主菜单占用，保持仅菜单行为。
  /// 应用主题菜单样式下，右键托盘改为弹出应用菜单窗口（仅 Windows 支持）。
  void _onTrayIconEvent(TrayIconEvent event) {
    if (event is TrayIconDoubleClickedEvent && !isLinux) {
      showWindow();
      return;
    }
    if (event is TrayIconRightClickedEvent && _style == TrayMenuStyle.appTheme) {
      unawaited(_popupWindows.toggleTrayMenu());
    }
  }

  void _watchDevAlive(DeviceLifecycleEvent event) {
    _tooltipTimer?.cancel();
    _tooltipTimer = Timer(1.s, () {
      // 闪烁期间图标由 flashTray 接管，避免此处更新把闪烁图标覆盖
      if (_flashing) {
        return;
      }
      _updateDevAliveTooltip(appName);
    });
  }

  /// 按在线配对设备数量刷新托盘图标与 tooltip
  void _resetIcon() {
    var icon = _warningIcon;
    try {
      final onlineList = _deviceState.onlineAndPairedList;
      if (onlineList.isNotEmpty) {
        icon = _normalIcon;
      }
    } catch (_) {
      //ignored
    }
    _trayIcon?.icon = icon;
    _updateToolTip(appName);
  }

  /// 释放托盘监听与原生资源
  void _dispose() {
    _tooltipTimer?.cancel();
    _deviceLifecycleSubscription?.cancel();

    final trayIcon = _trayIcon;
    final trayIconListenerId = _trayIconListenerId;
    if (trayIcon != null && trayIconListenerId != null) {
      trayIcon.removeListener(trayIconListenerId);
    }
    final showWindowItem = _showWindowItem;
    final showWindowItemListenerId = _showWindowItemListenerId;
    if (showWindowItem != null && showWindowItemListenerId != null) {
      showWindowItem.removeListener(showWindowItemListenerId);
    }
    final exitAppItem = _exitAppItem;
    final exitAppItemListenerId = _exitAppItemListenerId;
    if (exitAppItem != null && exitAppItemListenerId != null) {
      exitAppItem.removeListener(exitAppItemListenerId);
    }

    trayIcon?.dispose();
    _trayMenu?.dispose();
    _showWindowItem?.dispose();
    _exitAppItem?.dispose();
    _normalIcon?.dispose();
    _warningIcon?.dispose();
    _blankIcon?.dispose();
    _trayIcon = null;
    _trayIconListenerId = null;
    _trayMenu = null;
    _showWindowItem = null;
    _exitAppItem = null;
    _showWindowItemListenerId = null;
    _exitAppItemListenerId = null;
    _normalIcon = null;
    _warningIcon = null;
    _blankIcon = null;
    _menuStyle = null;
  }

  /// 设置托盘 tooltip。
  /// Linux 无 tooltip 能力，改为 setTitle 展示应用名。
  void _updateToolTip(String toolTip) {
    final trayIcon = _trayIcon;
    if (trayIcon == null) {
      return;
    }
    if (!isLinux) {
      trayIcon.setTooltip(toolTip);
    } else {
      trayIcon.setTitle(appName);
    }
  }

  /// 重建托盘右键菜单
  /// [registerKey] 为 true 时同时注册显示主窗口与退出程序热键。
  Future<void> updateTrayMenus([bool registerKey = true]) async {
    final showHotKeys = _hotKeySettings.showMainWindows;
    final exitHotKeys = _hotKeySettings.exitAppHotKeys;
    final showWindowLabel = _menuLabel(l10n.showMainWindow, _hotKeyDesc(showHotKeys));
    final exitAppLabel = _menuLabel(l10n.exitApp, _hotKeyDesc(exitHotKeys));
    _showWindowItem?.label = showWindowLabel;
    _exitAppItem?.label = exitAppLabel;
    // 应用主题菜单样式下右键走弹窗菜单，系统菜单不挂载。
    if (_style == TrayMenuStyle.appTheme) {
      _trayIcon?.setContextMenu(null);
    } else {
      _applyTrayMenu();
    }
    if (registerKey) {
      try {
        if (showHotKeys.isNotEmpty) {
          await _hotKeyService.registerShowMainWindow(toSystemHotKey(showHotKeys));
        }
      } catch (err, stack) {
        logger.error(tag, err, stack);
      }
      try {
        if (exitHotKeys.isNotEmpty) {
          await _hotKeyService.registerExitApp(toSystemHotKey(exitHotKeys));
        }
      } catch (err, stack) {
        logger.error(tag, err, stack);
      }
    }
  }

  /// 重新挂载菜单；Linux 托盘宿主依赖该调用收到 LayoutUpdated 才会刷新菜单
  void _applyTrayMenu() {
    final menu = _trayMenu;
    if (menu == null) {
      return;
    }
    _trayIcon?.setContextMenu(menu);
  }

  /// 热键码串转换为展示文本，转换失败时返回空串。
  String _hotKeyDesc(String keyCodes) {
    if (keyCodes.isEmpty) {
      return '';
    }
    try {
      return toSystemHotKey(keyCodes).desc;
    } catch (err, stack) {
      logger.error(tag, err, stack);
      return '';
    }
  }

  String _menuLabel(String label, String hotKeyDesc) {
    return hotKeyDesc.isEmpty ? label : '$label  $hotKeyDesc';
  }

  /// 以正常态图标闪烁托盘，用于提示设备连接成功等事件。
  Future<void> flashTrayNormal([String? toolTip]) => flashTray(_normalIcon, toolTip: toolTip);

  /// 以警告态图标闪烁托盘，用于提示连接断开等异常事件。
  Future<void> flashTrayWarning([String? toolTip]) => flashTray(_warningIcon, toolTip: toolTip);

  /// 图标闪烁核心流程；结束后必须恢复原图标，避免停留在空白状态。
  Future<void> flashTray(native.Image? icon, {
    Duration? totalDuration,
    Duration? intervalDuration,
    String? toolTip,
  }) async {
    intervalDuration ??= const Duration(milliseconds: 300);
    totalDuration ??= const Duration(seconds: 5);

    if (_flashing) {
      return;
    }
    _flashing = true;
    try {
      final endTime = DateTime.now().add(totalDuration);
      DateTime now;
      if (toolTip != null) {
        _updateDevAliveTooltip(toolTip);
      }
      do {
        _trayIcon?.icon = _blankIcon;
        await Future.delayed(intervalDuration);

        _trayIcon?.icon = icon;
        await Future.delayed(intervalDuration);

        now = DateTime.now();
      } while (now.isBefore(endTime));
    } finally {
      // 无论闪烁是否异常中断，都必须恢复托盘图标，否则会停留在空白状态（任务栏找不到图标）。
      _flashing = false;
      _trayIcon?.icon = _blankIcon;
      await Future.delayed(intervalDuration);
      _resetIcon();
      _updateDevAliveTooltip(appName);
    }
  }

  /// 更新 tooltip 并同步图标状态为在线/警告
  void _updateDevAliveTooltip(String firstContent) {
    final onlineList = _deviceState.onlineList;
    final pairedDevIds = _deviceState.pairedList.map((device) => device.guid).toSet();
    var pairedCnt = 0;
    var unpairedCnt = 0;
    for (var device in onlineList) {
      if (pairedDevIds.contains(device.guid)) {
        pairedCnt++;
      } else {
        unpairedCnt++;
      }
    }
    _updateToolTip(
      l10n.trayDevAliveTooltip(firstContent, pairedCnt.toString(), unpairedCnt.toString()),
    );
    _trayIcon?.icon = pairedCnt <= 0 ? _warningIcon : _normalIcon;
  }

  /// 显示主窗口并聚焦。
  void showWindow() async {
    _windowService.showApp();
  }

  /// 退出应用。
  Future<void> exitApp() async {
    await _windowService.exitApp();
  }
}
