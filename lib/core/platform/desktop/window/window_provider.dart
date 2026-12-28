// ignore_for_file: implementation_imports, invalid_use_of_internal_member

import 'dart:async';
import 'dart:io';
import 'dart:ui';

import 'package:clipshare/core/constants/platform_constants.dart';
import 'package:clipshare/core/extensions/ref_extension.dart';
import 'package:clipshare/core/platform/desktop/hotkey/hot_key_provider.dart';
import 'package:clipshare/core/platform/desktop/window/main_window_show_gate.dart';
import 'package:clipshare/core/platform/desktop/window/main_window_visibility_provider.dart';
import 'package:clipshare/core/platform/desktop/window/popup_window/popup_windows_provider.dart';
import 'package:clipshare/core/platform/desktop/window/window_control_provider.dart';
import 'package:clipshare/core/settings/preference/preference_settings_provider.dart';
import 'package:clipshare/shared/extensions/size_extension.dart';
import 'package:clipshare/shared/utils/log.dart';
import 'package:clipshare/shared/utils/main_window_holder.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nativeapi_flutter/nativeapi_flutter.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'window_provider.g.dart';

/// 主窗口原生句柄。
///
/// 桌面端由 `main()` 在启动时创建窗口并通过 override 注入：那时还没有任何弹窗，
/// `WindowManager.getCurrent()` 必定返回主窗口；运行期弹窗获得焦点后
/// `getCurrent()` 会返回弹窗句柄，不能再用来取主窗口。
final mainWindowProvider = Provider<Window?>((ref) => null);

/// 主窗口生命周期服务。
///
/// 负责接管系统关闭行为、显示主窗口以及安全退出应用。
@Riverpod(keepAlive: true)
class WindowNotifier extends _$WindowNotifier {
  static const tag = 'WindowNotifier';

  HotKeyNotifier get _hotKeyService => ref.read(hotKeyProvider.notifier);

  MainWindowVisibility get _windowVisibility => ref.read(mainWindowVisibilityProvider.notifier);

  PopupWindows get _popupWindows => ref.read(popupWindowsProvider.notifier);

  /// 主窗口窗体控制；全屏状态经它同步给标题栏布局。
  WindowControlNotifier get _windowControl => ref.read(windowControlProvider(null).notifier);

  Window? get _window => ref.read(mainWindowProvider);

  bool get _rememberWindowSize => ref.read(preferenceSettingsProvider).value?.rememberWindowSize ?? false;

  bool _initialized = false;
  ListenerId? _listenerId;

  /// 应用级事件监听 id；用于 Dock 点击重开。
  ListenerId? _appListenerId;

  @override
  void build() {
    ref.onDispose(_removeListener);
    ref.onDispose(_removeAppListener);
    if (!isDesktop) {
      return;
    }
    _init();
    _listenAppReopened();
  }

  /// 注册主窗口事件监听与关闭拦截；关闭拦截依赖该监听，必须早于窗口显示。
  void _init() {
    if (_initialized) {
      return;
    }
    final window = _window;
    if (window == null) {
      logger.warn(tag, 'main window handle not found');
      return;
    }
    _initialized = true;
    _listenerId = window.addListener(_handleWindowEvent);
    // 系统关闭请求由主窗口 delegate 转交，收敛为隐藏到托盘。
    MainWindowHolder.onCloseRequested = _handleCloseRequested;
  }

  /// 注销主窗口事件监听与关闭拦截。
  void _removeListener() {
    if (identical(MainWindowHolder.onCloseRequested, _handleCloseRequested)) {
      MainWindowHolder.onCloseRequested = null;
    }
    final listenerId = _listenerId;
    _listenerId = null;
    if (listenerId == null) {
      return;
    }
    _window?.removeListener(listenerId);
  }

  /// 监听 Dock 点击重开：原生侧不再直接改可见性，统一走 [showApp]。
  ///
  /// 绕开 [showApp] 会让可见性状态停在隐藏，主窗口的 Ticker 被永久停掉。
  void _listenAppReopened() {
    _appListenerId = Application.instance.addListener((event) {
      if (event is ApplicationReopenedEvent) {
        showApp();
      }
    });
  }

  /// 注销应用级事件监听。
  void _removeAppListener() {
    final listenerId = _appListenerId;
    _appListenerId = null;
    if (listenerId == null) {
      return;
    }
    Application.instance.removeListener(listenerId);
  }

  /// 主窗口原生事件：关闭拦截、可见性同步、尺寸记忆与全屏状态同步。
  void _handleWindowEvent(WindowEvent event) {
    switch (event) {
      case WindowCloseRequestedEvent():
        // 临时分支：主窗口由 runner 持有时没有 Dart delegate 可转交关闭请求，
        // 只能在此拦截，否则系统关闭会直接销毁窗口。
        if (useRunnerMainWindow) {
          event.request.cancel();
          _handleCloseRequested();
        }
      case WindowFocusedEvent():
        _windowVisibility.update(visible: true);
      case WindowMinimizedEvent():
        _windowVisibility.update(visible: false);
      case WindowRestoredEvent():
        _windowVisibility.update(visible: true);
      case WindowResizedEvent():
        unawaited(_saveWindowSize(event.newSize.toSize()));
      case WindowEnteredFullScreenEvent():
        _windowControl.setFullScreen(true);
      case WindowExitedFullScreenEvent():
        _windowControl.setFullScreen(false);
      default:
    }
  }

  /// 系统关闭按钮只隐藏主窗口；退出流程先摘掉关闭拦截，再销毁或关闭窗口。
  void _handleCloseRequested() {
    hideApp();
    logger.debug(tag, 'main window close intercepted and hidden to tray');
  }

  /// 隐藏主窗口到托盘，并同步可见性以停掉后台 Ticker。
  void hideApp() {
    mainWindowShowGate.release();
    final window = _window;
    window?.hide();
    if (isMacOS) {
      window?.isVisibleInTaskbar = false;
    }
    _windowVisibility.update(visible: false);
  }

  /// 显示主窗口并前置激活，同时恢复 macOS 任务栏显示。
  void showApp() async {
    mainWindowShowGate.release();
    final window = _window;
    if (window == null) {
      return;
    }
    if (isMacOS) {
      window.isVisibleInTaskbar = true;
    }
    window.show();
    window.focus();
    _windowVisibility.update(visible: true);
  }

  /// 安全退出应用。
  Future<void> exitApp() async {
    // 先摘掉关闭拦截，否则 destroy/close 会再次被拦成隐藏。
    _removeListener();
    // 释放全部热键并按用户设置恢复 Win+V，须在退出进程前完成
    await _hotKeyService.releaseBeforeExit();
    _popupWindows.destroyAll();
    if (useRunnerMainWindow) {
      // 临时分支：主窗口由 runner 持有，只能走系统关闭，进程随后由 exit 收尾。
      final window = _window;
      window?.hide();
      window?.close();
      exit(0);
      return;
    }
    // 主窗口由 Dart 侧控制器持有，必须显式销毁原生窗口。
    final controller = MainWindowHolder.controller;
    if (controller != null && !controller.isDestroyed) {
      controller.destroy();
    }
    exit(0);
  }

  /// 按需保存窗口尺寸到配置并刷新偏好设置缓存。
  Future<void> _saveWindowSize(Size size) async {
    if (!_rememberWindowSize) {
      return;
    }
    await ref.configDao.addOrUpdate(.windowSize, size.str);
    ref.invalidate(preferenceSettingsProvider);
  }
}
