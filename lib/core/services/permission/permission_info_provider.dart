import 'dart:async';

import 'package:clipshare/core/constants/app_constants.dart';
import 'package:clipshare/core/constants/platform_constants.dart';
import 'package:clipshare/core/platform/channels/android/android_channel_provider.dart';
import 'package:clipshare/core/runtime/app_state/app_state_provider.dart';
import 'package:clipshare/core/services/permission/handlers/accessibility_permission_handler.dart';
import 'package:clipshare/core/services/permission/handlers/notification_record_permission_handler.dart';
import 'package:clipshare/core/services/permission/handlers/sms_permission_handler.dart';
import 'package:clipshare/core/services/permission/permission_helper.dart';
import 'package:clipshare/core/services/permission/permission_info.dart';
import 'package:clipshare/core/settings/clipboard/clipboard_settings.dart';
import 'package:clipshare/core/settings/clipboard/clipboard_settings_provider.dart';
import 'package:clipshare/l10n/l10n.dart';
import 'package:clipshare/shared/extensions/number_extension.dart';
import 'package:clipshare/shared/models/dialog_actions.dart';
import 'package:clipshare/shared/utils/dialog.dart';
import 'package:clipshare/shared/utils/log.dart';
import 'package:clipshare/shared/utils/toast.dart';
import 'package:flutter/widgets.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import 'handlers/clipboard_permission_handler.dart';
import 'handlers/float_permission_handler.dart';
import 'handlers/ignore_battery_permission_handler.dart';
import 'handlers/ios_photos_handler.dart';
import 'handlers/notify_permission_handler.dart';

part 'permission_info_provider.g.dart';

@Riverpod(keepAlive: true)
class PermissionInfoNotifier extends _$PermissionInfoNotifier with WidgetsBindingObserver {
  static const tag = 'PermissionInfoNotifier';

  /// 无障碍权限检查进行中，避免启动与回前台并发重复检查或弹窗。
  bool _checkingAccessibilityPermission = false;

  /// 无障碍授权引导弹窗展示中，避免重复弹出。
  bool _showingAccessibilityDialog = false;

  /// 启动权限引导是否已执行，避免重复触发弹窗。
  bool _startupPermissionsPrompted = false;

  //通知权限
  late NotifyPermissionHandler _notifyHandler;

  //悬浮窗权限
  late FloatPermissionHandler _floatHandler;

  //检查短信权限
  late SmsPermissionHandler _smsHandler;

  //剪贴板权限
  final _clipboardHandler = ClipboardPermissionHandler();

  //检查电池优化
  final _ignoreBatteryHandler = IgnoreBatteryPermissionHandler();

  //检查无障碍相册权限
  final _accessibilityHandler = AccessibilityPermissionHandler();

  //检查通知记录权限
  final _notificationRecordHandler = NotificationRecordPermissionHandler();

  //检查IOS相册权限
  final _iosPhotosHandler = IosPhotosPermissionHandler();

  Future<ClipboardSettings> get _clipboardSettings => ref.read(clipboardSettingsProvider.future);

  AppStateNotifier get _appStateNotifier => ref.read(appStateProvider.notifier);

  bool get _ignoreAccessibility => ref.read(appStateProvider).ignoreAccessibility;

  @override
  Future<PermissionInfo> build() async {
    final androidChannel = ref.read(androidChannelProvider.notifier);
    _notifyHandler = NotifyPermissionHandler(androidChannel);
    _floatHandler = FloatPermissionHandler(androidChannel);
    _smsHandler = SmsPermissionHandler();
    WidgetsBinding.instance.addObserver(this);
    ref.onDispose(_onDispose);
    return await _updatePermissionInfo();
  }

  Future<PermissionInfo> _updatePermissionInfo() async {
    final hasNotifyPermission = await _notifyHandler.hasPermission();
    final hasNotificationRecordPermission = await _notificationRecordHandler.hasPermission();
    final hasFloatWindowPermission = await _floatHandler.hasPermission();
    final hasIgnoreBatteryPermission = await _ignoreBatteryHandler.hasPermission();
    final hasSmsReadPermission = await _smsHandler.hasPermission();
    final hasAccessibilityPermission = await _accessibilityHandler.hasPermission();
    final hasIOSPhotosPermission = await _iosPhotosHandler.hasPermission();
    final hasClipboardPermission = await _clipboardHandler.hasPermission();
    return PermissionInfo(
      hasNotifyPermission: hasNotifyPermission,
      hasNotificationRecordPermission: hasNotificationRecordPermission,
      hasFloatWindowPermission: hasFloatWindowPermission,
      hasIgnoreBatteryPermission: hasIgnoreBatteryPermission,
      hasSmsReadPermission: hasSmsReadPermission,
      hasAccessibilityPermission: hasAccessibilityPermission,
      hasIOSPhotosPermission: hasIOSPhotosPermission,
      hasClipboardPermission: hasClipboardPermission,
    );
  }

  @override
  Future<void> didChangeAppLifecycleState(AppLifecycleState state) async {
    switch (state) {
      case AppLifecycleState.resumed:
        await _refreshPermissionInfo();
        break;
      default:
    }
  }

  /// 重新查询全部权限并更新缓存快照。
  Future<PermissionInfo> _refreshPermissionInfo() async {
    final permissionInfo = await _updatePermissionInfo();
    if (!ref.mounted) {
      return permissionInfo;
    }
    state = AsyncData(permissionInfo);
    return permissionInfo;
  }

  void _onDispose() {
    WidgetsBinding.instance.removeObserver(this);
  }

  Future<void> requestNotificationPermission(BuildContext context) {
    return _notifyHandler.request(context);
  }

  Future<void> requestFloatWindowPermission(BuildContext context) {
    return _floatHandler.request(context);
  }

  Future<void> requestIgnoreBatteryPermission(BuildContext context) {
    return _ignoreBatteryHandler.request(context);
  }

  /// 请求无障碍权限并刷新状态；自动授权不一定触发应用恢复事件。
  Future<void> requestAccessibilityPermission(BuildContext context) async {
    await _accessibilityHandler.request(context);
    await _refreshPermissionInfo();
  }

  /// 按来源记录开关与授权状态同步无障碍权限，权限缺失时尝试 Shizuku/root 静默授权。
  ///
  /// 返回当前是否已授权；[showDialog] 为 true 且仍缺失授权时弹出授权引导。
  Future<bool> syncAccessibilityPermission({bool showDialog = false}) async {
    if (!isAndroid || _checkingAccessibilityPermission) {
      return false;
    }
    _checkingAccessibilityPermission = true;
    try {
      final settings = await _clipboardSettings;
      var granted = await _accessibilityHandler.hasPermission();
      if (!granted && settings.sourceRecord && !_ignoreAccessibility) {
        final workingMode = settings.workingMode;
        if (workingMode == .shizuku || workingMode == .root) {
          await PermissionHelper.tryAutoGrantAndroidAccessibilityPerm();
          // 系统写入无障碍设置后服务状态可能延迟刷新，等待后再复查
          await Future.delayed(1.s);
          granted = await _accessibilityHandler.hasPermission();
        }
      }
      if (state.value?.hasAccessibilityPermission != granted) {
        await _refreshPermissionInfo();
      }
      if (!granted && showDialog && settings.sourceRecord && !_ignoreAccessibility) {
        await _showAccessibilityPermissionDialog();
      }
      return granted;
    } finally {
      _checkingAccessibilityPermission = false;
    }
  }

  /// 提示来源记录缺少无障碍权限，并引导用户授权或暂不处理。
  Future<void> _showAccessibilityPermissionDialog() async {
    if (_showingAccessibilityDialog) {
      return;
    }
    final context = navigatorKey.currentContext;
    if (context == null || !context.mounted) {
      return;
    }
    _showingAccessibilityDialog = true;
    try {
      final dialog = await dialogManager.tips(
        context,
        text: l10n.noAccessibilityPermTips,
        actions: DialogActions(
          confirm: DialogAction(
            text: l10n.goAuthorize,
            onPressed: () {
              unawaited(_authorizeAccessibility());
            },
          ),
          cancel: const DialogAction(),
          neutral: DialogAction(
            text: l10n.notNow,
            onPressed: () {
              _appStateNotifier.updateIgnoreAccessibility(true);
            },
          ),
        ),
      );
      if (dialog == null) {
        return;
      }
      await dialog.future;
    } finally {
      _showingAccessibilityDialog = false;
    }
  }

  /// 从授权引导发起无障碍授权，自动授权生效时提示成功。
  Future<void> _authorizeAccessibility() async {
    final context = navigatorKey.currentContext;
    if (context == null || !context.mounted) {
      return;
    }
    try {
      await requestAccessibilityPermission(context);
      // 自动写入 secure settings 后系统服务列表可能稍后才同步，等待后再刷新判定
      await Future.delayed(1.s);
      final permissionInfo = await _refreshPermissionInfo();
      if (permissionInfo.hasAccessibilityPermission && context.mounted) {
        toast.success(context, l10n.requestSuccess);
      }
    } catch (err, stack) {
      logger.error(tag, err, stack);
      if (context.mounted) {
        toast.warn(context, l10n.requestFailed);
      }
    }
  }

  /// 请求通知历史访问权限并刷新状态；系统设置页返回后更新授权快照。
  Future<void> requestNotificationRecordPermission(BuildContext context) async {
    await _notificationRecordHandler.request(context);
    await _refreshPermissionInfo();
  }

  Future<void> requestSmsPermission(BuildContext context) {
    return _smsHandler.request(context);
  }

  Future<void> requestIosPhotosPermission(BuildContext context) {
    return _iosPhotosHandler.request(context);
  }
  Future<void> requestClipboardPermission(BuildContext context) {
    return _clipboardHandler.request(context);
  }

  /// 启动后对缺失的悬浮窗与通知权限发起引导。
  ///
  /// 本次启动仅执行一次，缺失项按顺序引导，避免多个授权弹窗重叠。
  Future<void> requestMissingStartupPermissions() async {
    if (!isAndroid || _startupPermissionsPrompted) {
      return;
    }
    final context = navigatorKey.currentContext;
    if (context == null || !context.mounted) {
      return;
    }
    _startupPermissionsPrompted = true;
    final missingFloatPermission = !await _floatHandler.hasPermission();
    if (!context.mounted) {
      return;
    }
    if (missingFloatPermission) {
      await _floatHandler.request(context);
      if (!ref.mounted || !context.mounted) {
        return;
      }
    }
    final missingNotifyPermission = !await _notifyHandler.hasPermission();
    if (!context.mounted) {
      return;
    }
    if (missingNotifyPermission) {
      await _notifyHandler.request(context);
    }
  }
}
