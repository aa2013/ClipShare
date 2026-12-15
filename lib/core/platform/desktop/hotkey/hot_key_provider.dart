import 'dart:async';

import 'package:clipshare/core/constants/app_constants.dart';
import 'package:clipshare/core/constants/default_settings_constants.dart';
import 'package:clipshare/core/constants/platform_constants.dart';
import 'package:clipshare/core/platform/desktop/hotkey/windows_win_v_takeover.dart';
import 'package:clipshare/core/platform/desktop/selection/desktop_selected_files_provider.dart';
import 'package:clipshare/core/platform/desktop/tray/tray_provider.dart';
import 'package:clipshare/core/platform/desktop/window/main_window_provider.dart';
import 'package:clipshare/core/platform/desktop/window/popup_window/popup_windows_provider.dart';
import 'package:clipshare/core/services/notify/notify_provider.dart';
import 'package:clipshare/core/settings/hotkey/hotkey_settings.dart';
import 'package:clipshare/core/settings/hotkey/hotkey_settings_provider.dart';
import 'package:clipshare/l10n/l10n.dart';
import 'package:clipshare/shared/enums/hot_key_type.dart';
import 'package:clipshare/shared/enums/popup_window/popup_kind.dart';
import 'package:clipshare/shared/extensions/number_extension.dart';
import 'package:clipshare/shared/utils/hotkey_util.dart';
import 'package:clipshare/shared/utils/log.dart';
import 'package:hotkey_manager/hotkey_manager.dart';
import 'package:nativeapi_flutter/nativeapi_flutter.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'hot_key_provider.g.dart';

@Riverpod(keepAlive: true)
class HotKeyNotifier extends _$HotKeyNotifier {
  static const tag = 'HotKeyNotifier';

  /// 退出程序热键触发的通知 key
  static const exitAppNotifyKey = 'appExit';

  /// 退出程序通知展示时长，到时自动取消
  static final exitAppNotifyDuration = 2.s;

  Map<HotKeyType, HotKey> get _registeredHotKeys => state.requireValue;

  HotkeySettings get _hotKeySettings => ref.read(hotkeySettingsProvider).requireValue;

  TrayNotifier get _tray => ref.read(trayProvider.notifier);

  NotifyNotifier get _notify => ref.read(notifyProvider.notifier);

  Window? get _mainWindow => ref.read(mainWindowProvider);

  PopupWindows get _popupWindows => ref.read(popupWindowsProvider.notifier);

  DesktopSelectedFilesNotifier get _desktopSelectedFiles => ref.read(desktopSelectedFilesProvider.notifier);

  /// 完成平台初始化后返回注册表，确保 .future 不会被中途发布的状态提前完成。
  @override
  Future<Map<HotKeyType, HotKey>> build() async {
    ref.onDispose(_dispose);
    if (!isDesktop) {
      return const {};
    }
    return _init();
  }

  /// 获取指定类型当前已注册的热键
  HotKey? getByType(HotKeyType type) {
    return _registeredHotKeys[type];
  }

  /// 历史弹窗热键
  Future<void> registerHistoryWindow(HotKey key) async {
    await unRegister(.historyWindow);
    await _registerHistoryWindow(key);
    if (ref.mounted) {
      state = AsyncData(Map.unmodifiable({..._registeredHotKeys, HotKeyType.historyWindow: key}));
    }
  }

  /// 向平台注册 [key] 及其回调，供初始化和运行期共用，不发布状态。
  Future<void> _registerHistoryWindow(HotKey key) async {
    await hotKeyManager.register(
      key,
      keyDownHandler: (hotKey) async {
        // 历史弹窗切换：按偏好决定关闭、重定位或恢复记忆的位置/尺寸
        await _popupWindows.toggle(PopupKind.history);
      },
    );
  }

  /// 文件发送弹窗热键
  Future<void> registerFileSync(HotKey key) async {
    await unRegister(.fileSender);
    await _registerFileSync(key);
    if (ref.mounted) {
      state = AsyncData(Map.unmodifiable({..._registeredHotKeys, HotKeyType.fileSender: key}));
    }
  }

  /// 向平台注册 [key] 及其回调，供初始化和运行期共用，不发布状态。
  Future<void> _registerFileSync(HotKey key) async {
    await hotKeyManager.register(
      key,
      keyDownHandler: (hotKey) async {
        // 选区必须在弹窗置前前读取：Windows 原生按前台窗口匹配资源管理器
        final entries = await _desktopSelectedFiles.readSelectedEntries();
        // 发送弹窗切换
        final shown = await _popupWindows.toggle(.send);
        if (shown) {
          _desktopSelectedFiles.emitSelectedEntries(entries);
        }
      },
    );
  }

  /// 显示主窗口热键
  Future<void> registerShowMainWindow(HotKey key) async {
    await unRegister(.showMainWindows);
    await hotKeyManager.register(
      key,
      keyDownHandler: (hotKey) async {
        logger.debug(tag, 'ShowMainWindow HotKey Down');
        _tray.showWindow();
        //临时让其置顶显示然后再恢复，否则可能被其他应用盖住
        final window = _mainWindow;
        window?.isAlwaysOnTop = true;
        window?.isAlwaysOnTop = false;
      },
    );
    if (ref.mounted) {
      state = AsyncData(Map.unmodifiable({..._registeredHotKeys, HotKeyType.showMainWindows: key}));
    }
  }

  /// 退出程序热键
  Future<void> registerExitApp(HotKey key) async {
    await unRegister(.exitApp);
    await hotKeyManager.register(
      key,
      keyDownHandler: (hotKey) async {
        logger.debug(tag, 'ExitApp HotKey Down');
        final content = l10n.exitAppViaHotKey(appName);
        final notifyId = await _notify.notify(content: content, key: exitAppNotifyKey);
        if (notifyId != null) {
          await Future.delayed(exitAppNotifyDuration);
          _notify.cancel(exitAppNotifyKey, notifyId);
        }
        unawaited(_tray.exitApp());
      },
    );
    if (ref.mounted) {
      state = AsyncData(Map.unmodifiable({..._registeredHotKeys, HotKeyType.exitApp: key}));
    }
  }

  /// 注销 [type] 的平台热键；仅在成功后移除对应运行态。
  Future<void> unRegister(HotKeyType type) async {
    final key = _registeredHotKeys[type];
    if (key == null) {
      return;
    }
    await hotKeyManager.unregister(key);
    if (ref.mounted && identical(_registeredHotKeys[type], key)) {
      state = AsyncData(Map.unmodifiable({..._registeredHotKeys}..remove(type)));
    }
  }

  /// 平台注销全部热键后清空运行态，失败时保留登记信息。
  Future<void> unRegisterAll() async {
    await hotKeyManager.unregisterAll();
    if (ref.mounted) {
      state = const AsyncData({});
    }
  }

  /// 退出前释放全部热键，并按用户设置恢复 Win+V，避免接管状态在 Explorer 中长期残留。
  Future<void> releaseBeforeExit() async {
    try {
      await unRegisterAll();
    } catch (err, stack) {
      logger.error(tag, err, stack);
    }
    if (!isWindows) {
      return;
    }
    final hotKeySettings = _hotKeySettings;
    if (!hotKeySettings.takeOverWinV || !hotKeySettings.restoreWinVOnExit) {
      return;
    }
    try {
      final changed = await restoreWinV();
      if (changed) {
        await restartExplorer();
      }
    } catch (err, stack) {
      logger.error(tag, err, stack);
    }
  }

  /// 启动初始化：先确保 Win+V 接管状态与注册表一致，再按配置注册热键。
  Future<Map<HotKeyType, HotKey>> _init() async {
    final keys = <HotKeyType, HotKey>{};
    await hotKeyManager.unregisterAll();
    await _ensureWinVTakeover();
    final hotKeySettings = _hotKeySettings;
    //接管 Win+V 时历史弹窗固定使用 Win+V
    final historyWindowHotKeys = hotKeySettings.takeOverWinV ? winVHistoryWindowKeys : hotKeySettings.historyWindowHotKeys;
    if (historyWindowHotKeys.isNotEmpty) {
      final hotKey = toSystemHotKey(historyWindowHotKeys);
      await _registerHistoryWindow(hotKey);
      keys[.historyWindow] = hotKey;
    }
    if (hotKeySettings.syncFileHotKeys.isNotEmpty) {
      final hotKey = toSystemHotKey(hotKeySettings.syncFileHotKeys);
      await _registerFileSync(hotKey);
      keys[.fileSender] = hotKey;
    }
    return Map.unmodifiable(keys);
  }

  /// 接管开关开启但注册表未禁用 Win+V 时写回注册表并重启 Explorer，仅 Windows 生效。
  Future<void> _ensureWinVTakeover() async {
    if (!isWindows) {
      return;
    }
    if (!_hotKeySettings.takeOverWinV) {
      return;
    }
    final disabled = await isWinVDisabled();
    if (!disabled) {
      final changed = await takeOverWinV();
      if (changed) {
        await restartExplorer();
      }
    }
  }

  Future<void> _dispose() async {
    try {
      await hotKeyManager.unregisterAll();
    } catch (err, stack) {
      logger.error(tag, err, stack);
    }
  }
}
