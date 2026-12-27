import 'package:clipshare/core/constants/platform_constants.dart';
import 'package:clipshare/core/platform/desktop/window/main_window_provider.dart';
import 'package:clipshare/core/platform/desktop/window/popup_window/popup_windows_provider.dart';
import 'package:clipshare/core/platform/desktop/window/window_control_clicked_listener.dart';
import 'package:clipshare/core/platform/desktop/window/window_control_state.dart';
import 'package:clipshare/core/platform/desktop/window/window_provider.dart';
import 'package:clipshare/shared/utils/log.dart';
import 'package:nativeapi_flutter/nativeapi_flutter.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'window_control_provider.g.dart';

/// 桌面端窗体控制（最大化/最小化/关闭等）运行时能力。
///
/// 按原生窗口区分状态：[windowId] 为空表示主窗口，其余为弹窗窗口。
@Riverpod(keepAlive: true)
class WindowControlNotifier extends _$WindowControlNotifier {
  static const _tag = 'WindowControlNotifier';
  final List<WindowControlClickedListener> _listeners = [];

  WindowId? _windowId;

  WindowNotifier get _windowService => ref.read(windowProvider.notifier);

  PopupWindows get _popupWindows => ref.read(popupWindowsProvider.notifier);

  Window? get _window {
    final windowId = _windowId;
    if (windowId == null) {
      return ref.read(mainWindowProvider);
    }
    return WindowManager.instance.get(windowId);
  }

  @override
  WindowControlState build(WindowId? windowId) {
    _windowId = windowId;
    final window = _window;
    if (!isDesktop || window == null) {
      return const WindowControlState();
    }
    return WindowControlState(
      maxWindow: window.isMaximized,
      closeable: window.isClosable,
      minimizable: window.isMinimizable,
      maximizable: window.isMaximizable,
      resizable: window.isResizable,
      fullScreen: window.isFullScreen,
    );
  }

  /// 同步系统全屏状态；窗口进入/退出全屏本身由原生驱动，这里只跟着刷新。
  void setFullScreen(bool fullScreen) {
    if (state.fullScreen == fullScreen) {
      return;
    }
    state = state.copyWith(fullScreen: fullScreen);
  }

  /// 注册窗体控制按钮点击监听
  void addListener(WindowControlClickedListener listener) {
    if (_listeners.contains(listener)) {
      return;
    }
    _listeners.add(listener);
  }

  /// 移除窗体控制按钮点击监听。
  void removeListener(WindowControlClickedListener listener) {
    _listeners.remove(listener);
  }

  /// 设置是否允许最小化。
  void setMinimizable(bool minimizable) {
    if (!isDesktop) {
      return;
    }
    final window = _window;
    if (window == null) {
      return;
    }
    window.isMinimizable = minimizable;
    state = state.copyWith(minimizable: minimizable);
  }

  /// 设置是否允许最大化。
  void setMaximizable(bool maximizable) {
    if (!isDesktop) {
      return;
    }
    final window = _window;
    if (window == null) {
      return;
    }
    window.isMaximizable = maximizable;
    state = state.copyWith(maximizable: maximizable);
  }

  /// 设置是否允许关闭。
  void setCloseable(bool closeable) {
    if (!isDesktop) {
      return;
    }
    final window = _window;
    if (window == null) {
      return;
    }
    window.isClosable = closeable;
    state = state.copyWith(closeable: closeable);
  }

  /// 设置是否允许调整窗体大小。
  void setResizable(bool resizable) {
    if (!isDesktop) {
      return;
    }
    final window = _window;
    if (window == null) {
      return;
    }
    window.isResizable = resizable;
    state = state.copyWith(resizable: resizable);
  }

  /// 最大化窗口并通知监听者。
  void maximize() {
    if (!isDesktop) {
      return;
    }
    final window = _window;
    if (window == null) {
      return;
    }
    window.maximize();
    state = state.copyWith(maxWindow: true);
    _notifyListeners((listener) => listener.onMaximizeBtnClicked());
  }

  /// 最小化窗口并通知监听者。
  void minimize() {
    if (!isDesktop) {
      return;
    }
    final window = _window;
    if (window == null) {
      return;
    }
    window.minimize();
    final windowId = _windowId;
    if (windowId != null) {
      // 弹窗是无任务栏工具窗口，最小化后只能由槽位切换恢复。
      _popupWindows.markMinimizedByWindowId(windowId);
    }
    state = state.copyWith(maxWindow: false);
    _notifyListeners((listener) => listener.onMinimizeBtnClicked());
  }

  /// 还原最大化窗口并通知监听者。
  void unMaximize() {
    if (!isDesktop) {
      return;
    }
    final window = _window;
    if (window == null) {
      return;
    }
    window.unmaximize();
    state = state.copyWith(maxWindow: false);
    _notifyListeners((listener) => listener.onUnMaximizeBtnClicked());
  }

  /// 关闭或隐藏窗口并通知监听者。
  ///
  /// [isHide] 为 true 时隐藏窗口：主窗口隐藏到托盘，弹窗隐藏槽位。
  void close([bool isHide = false]) {
    if (!isDesktop) {
      return;
    }
    final window = _window;
    if (window == null) {
      return;
    }
    if (isHide) {
      final windowId = _windowId;
      if (windowId == null) {
        _windowService.hideApp();
      } else {
        _popupWindows.hideByWindowId(windowId);
      }
    } else {
      window.close();
    }
    _notifyListeners((listener) => listener.onCloseBtnClicked(isHide));
  }

  /// 设置窗口是否置顶，并同步 [WindowControlState.alwaysOnTop]。
  void setAlwaysOnTop(bool top) {
    if (!isDesktop) {
      return;
    }
    final window = _window;
    if (window == null) {
      return;
    }
    window.isAlwaysOnTop = top;
    state = state.copyWith(alwaysOnTop: top);
  }

  /// 设置历史弹窗是否固定（固定后失焦不自动关闭）。
  void setHistoryPopupPinned(bool pinned) {
    state = state.copyWith(historyPopupPinned: pinned);
  }

  /// 快照遍历，避免回调内增删 listener 触发 ConcurrentModificationError。
  void _notifyListeners(void Function(WindowControlClickedListener listener) action) {
    for (final listener in List<WindowControlClickedListener>.of(_listeners)) {
      try {
        action(listener);
      } catch (err, stack) {
        logger.error(_tag, err, stack);
      }
    }
  }
}
