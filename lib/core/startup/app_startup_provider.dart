import 'dart:ui';

import 'package:clipshare/core/constants/app_constants.dart';
import 'package:clipshare/core/constants/platform_constants.dart';
import 'package:clipshare/core/database/app_database_provider.dart';
import 'package:clipshare/core/extensions/ref_extension.dart';
import 'package:clipshare/core/platform/android/android_external_file_receive_provider.dart';
import 'package:clipshare/core/platform/android/android_notification_listener_provider.dart';
import 'package:clipshare/core/platform/android/screenshot_detect_provider.dart';
import 'package:clipshare/core/platform/channels/android/android_channel_provider.dart';
import 'package:clipshare/core/platform/channels/clip/clip_channel_provider.dart';
import 'package:clipshare/core/platform/desktop/hotkey/hot_key_provider.dart';
import 'package:clipshare/core/platform/desktop/tray/tray_provider.dart';
import 'package:clipshare/core/platform/desktop/window/window_provider.dart';
import 'package:clipshare/core/runtime/app_state/app_state_provider.dart';
import 'package:clipshare/core/runtime/network/network_change_coordinator_provider.dart';
import 'package:clipshare/core/scheduler/scheduler_provider.dart';
import 'package:clipshare/core/services/clipboard/app_info_sync_provider.dart';
import 'package:clipshare/core/services/clipboard/clipboard_service_provider.dart';
import 'package:clipshare/core/services/clipboard/clipboard_source_provider.dart';
import 'package:clipshare/core/services/clipboard/ios_pip_provider.dart';
import 'package:clipshare/core/services/device/device_connection_notify_provider.dart';
import 'package:clipshare/core/services/device/device_provider.dart';
import 'package:clipshare/core/services/device/device_sync_provider.dart';
import 'package:clipshare/core/services/device/local_device_info_provider.dart';
import 'package:clipshare/core/services/history/data_cleanup_provider.dart';
import 'package:clipshare/core/services/history/history_recorder_provider.dart';
import 'package:clipshare/core/services/history/history_sync_provider.dart';
import 'package:clipshare/core/services/history/missing_data_sync_progress_provider.dart';
import 'package:clipshare/core/services/history/sync_auto_copy_provider.dart';
import 'package:clipshare/core/services/notify/notify_provider.dart';
import 'package:clipshare/core/services/permission/permission_info_provider.dart';
import 'package:clipshare/core/services/rules/rule_sync_provider.dart';
import 'package:clipshare/core/services/rules/rules_provider.dart';
import 'package:clipshare/core/services/rules/script_module_sync_provider.dart';
import 'package:clipshare/core/services/script/script_provider.dart';
import 'package:clipshare/core/services/script/script_sync_provider.dart';
import 'package:clipshare/core/services/tag/tag_provider.dart';
import 'package:clipshare/core/services/tag/tag_sync_provider.dart';
import 'package:clipshare/core/services/transport/message_sync/ack_sync_consumer_provider.dart';
import 'package:clipshare/core/services/transport/message_sync/message_sync_provider.dart';
import 'package:clipshare/core/services/transport/message_sync/sync_receive_dispatcher_provider.dart';
import 'package:clipshare/core/services/transport/socket/direct/direct_provider.dart';
import 'package:clipshare/core/services/transport/socket/discovery/discovery_provider.dart';
import 'package:clipshare/core/services/transport/socket/forward/forward_server_provider.dart';
import 'package:clipshare/core/services/transport/socket/session/reconnect_provider.dart';
import 'package:clipshare/core/services/transport/socket/session/screen_missing_data_provider.dart';
import 'package:clipshare/core/services/transport/socket/session/session_provider.dart';
import 'package:clipshare/core/services/transport/storage/storage_provider.dart';
import 'package:clipshare/core/settings/app_paths/app_paths_provider.dart';
import 'package:clipshare/core/settings/app_update/app_update_settings_provider.dart';
import 'package:clipshare/core/settings/clipboard/clipboard_settings_provider.dart';
import 'package:clipshare/core/settings/data_cleanup/data_cleanup_config_provider.dart';
import 'package:clipshare/core/settings/device/device_settings_provider.dart';
import 'package:clipshare/core/settings/discovery/discovery_settings_provider.dart';
import 'package:clipshare/core/settings/float/float_window_settings_provider.dart';
import 'package:clipshare/core/settings/forward/forward_settings_provider.dart';
import 'package:clipshare/core/settings/hotkey/hotkey_settings_provider.dart';
import 'package:clipshare/core/settings/log/log_settings_provider.dart';
import 'package:clipshare/core/settings/material/material_effects_settings_provider.dart';
import 'package:clipshare/core/settings/notification/notification_settings_provider.dart';
import 'package:clipshare/core/settings/preference/appearance_settings_provider.dart';
import 'package:clipshare/core/settings/preference/preference_settings_provider.dart';
import 'package:clipshare/core/settings/quick_bar/quick_bar_config_provider.dart';
import 'package:clipshare/core/settings/security/security_settings_provider.dart';
import 'package:clipshare/core/settings/sync/sync_settings_provider.dart';
import 'package:clipshare/core/startup/update_download_cleanup.dart';
import 'package:clipshare/shared/enums/config_key.dart';
import 'package:clipshare/shared/utils/log.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart' show WidgetsBinding;
import 'package:flutter_riverpod/misc.dart';
import 'package:nativeapi_flutter/nativeapi_flutter.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'app_startup_provider.g.dart';

@riverpod
Future<void> appStartup(Ref ref) async {
  final appStateNotifier = ref.read(appStateProvider.notifier);
  //Riverpod 禁止一个 Provider 在其“构建期间”修改另一个 Provider 的状态。
  //此处增加 delayed 延迟到下一个任务执行
  await Future.delayed(Duration.zero, () {
    appStateNotifier.updateInitStatus(.initializing);
  });
  // 初始化平台通道
  _initChannels(ref);

  final List<Refreshable<Future>> preloadFutures = [
    appPathsProvider.future,
    appDbProvider.future,
    //日志开关配置尽早加载，使后续初始化阶段的日志可按开关落盘
    logSettingsProvider.future,
    schedulerProvider.future,
    notifyProvider.future,
    //region settings
    deviceSettingsProvider.future,
    localDeviceInfoProvider.future,
    materialEffectsSettingsProvider.future,
    preferenceSettingsProvider.future,
    appLaunchAtStartupProvider.future,
    startMiniProvider.future,
    languageProvider.future,
    appThemeProvider.future,
    dataCleanupConfigProvider.future,
    syncSettingsProvider.future,
    appUpdateSettingsProvider.future,
    securitySettingsProvider.future,
    discoverySettingsProvider.future,
    floatWindowSettingsProvider.future,
    notificationSettingsProvider.future,
    clipboardSettingsProvider.future,
    hotkeySettingsProvider.future,
    forwardSettingsProvider.future,
    quickBarConfigProvider.future,
    //endregion
    tagProvider.future,
    deviceProvider.future,
    clipboardSourceProvider.future,
    rulesExecutorProvider.future,
    scriptsProvider.future,
    historyRecorderProvider.future,
    permissionInfoProvider.future,
  ];
  //不要使用 Future.wait() 因为顺序不保证可能导致后续初始化失败
  for (var provider in preloadFutures) {
    await ref.read(provider);
  }
  // Android 10 以下固定使用 pre10 工作模式，需在剪贴板服务读取配置前写入默认工作模式
  if (isAndroid) {
    final localDeviceInfo = await ref.read(localDeviceInfoProvider.future);
    await ensureLegacyWorkingMode(ref, localDeviceInfo.androidOsVersion);
    // 恢复「不再提示 Shizuku 权限缺失」选择，授权恢复流程依赖该标记跳过重复弹窗
    final ignoreShizuku = await ref.configDao.getConfigByKey(ConfigKey.ignoreShizuku, false);
    appStateNotifier.updateIgnoreShizuku(ignoreShizuku);
  }
  await ref.read(clipboardProvider.future);

  // 数据同步接收先于传输服务订阅，避免启动期消息在无监听者时被丢弃
  ref.read(messageSyncProvider);
  ref.read(syncReceiveDispatcherProvider);
  ref.read(ackSyncConsumerProvider);
  ref.read(historySyncProvider);
  ref.read(tagSyncProvider);
  ref.read(deviceSyncProvider);
  ref.read(appInfoSyncProvider);
  ref.read(ruleSyncProvider);
  ref.read(scriptModuleSyncProvider);
  ref.read(scriptSyncProvider);

  // 固定定时任务注册表，需在进入 UI 前挂载，才能在 uiReady 后立即注册任务
  ref.read(schedulerRegistryProvider);

  // 数据清理服务
  ref.read(dataCleanupProvider);

  //自动复制与同步进度服务
  ref.read(syncAutoCopyProvider);
  ref.read(missingDataSyncProgressProvider);

  //设备连接通知服务，需在传输服务前订阅生命周期事件
  ref.read(deviceConnectionNotifyProvider);

  //传输服务相关
  ref.read(directProvider);
  ref.read(sessionProvider);
  //亮屏补数触发，依赖会话服务已挂载
  ref.read(screenMissingDataProvider);
  ref.read(reconnectProvider);
  ref.read(forwardServerProvider);
  ref.read(discoveryProvider);
  ref.read(storageProvider);
  ref.read(networkChangeCoordinatorProvider);

  if (isDesktop) {
    // 清理上次更新下载残留，避免更新包长期占用磁盘
    final appPaths = await ref.read(appPathsProvider.future);
    await clearUpdateDownloadDir(appPaths.updateDownloadFileDirPath);
    // 窗口服务管理，需先于托盘初始化
    ref.read(windowProvider);
    // 热键服务，注册热键需先于托盘
    await ref.read(hotKeyProvider.future);
    // 托盘服务
    await ref.read(trayProvider.future);
    // 窗口管理
    await _initWindowsManager(ref);
  }
  if (isAndroid) {
    await _initAndroid(ref);
  }
  if (isIOS) {
    await restoreIosPipOnStartup(ref);
  }
  // 启动预加载全部完成，标记为已初始化
  appStateNotifier.updateInitStatus(.initialized);
}

/// 按偏好初始化主窗口尺寸与标题栏样式，并在非最小化启动时显示窗口。
Future<void> _initWindowsManager(Ref ref) async {
  if (!isDesktop) {
    return;
  }
  final window = ref.read(mainWindowProvider);
  if (window == null) {
    logger.warn('appStartup', 'main window handle not found, skip window init');
    return;
  }
  final preferenceSettings = await ref.read(preferenceSettingsProvider.future);
  // 主窗口由 Dart 创建，视图尺寸改由引擎随窗口几何同步；首帧光栅化期间改动
  // 客户区会让 Metal 渲染目标与描述符尺寸不一致，因此等首帧完成后再调整。
  await WidgetsBinding.instance.endOfFrame;
  // 偏好中的 windowSize 是窗口外框尺寸。
  window.setSize(preferenceSettings.windowSize.toNative(), false);
  window.center();
  if (kReleaseMode) {
    window.minimumSize = const Size(mainWindowMinimumWidth * 1.0, 200).toNative();
  }
  if (isMacOS) {
    // 外框尺寸设置之后切换标题栏形态：内容区随之增减一个标题栏高度，外框保持不变。
    window.setContentUnderTitleBar(true);
  } else if (isUseCustomTitleBar){
    window.titleBarStyle = .hidden;
  }
  final startMini = await ref.read(startMiniProvider.future);
  if (startMini) {
    // 引擎首帧会自动显示窗口，最小化启动需显式收回，保持托盘常驻。
    window.hide();
    return;
  }
  final windowService = ref.read(windowProvider.notifier);
  windowService.showApp();
}

void _initChannels(Ref ref) {
  ref.read(clipChannelProvider);
  if (isAndroid) {
    ref.read(androidChannelProvider);
  }
}

Future<void> _initAndroid(Ref ref) async {
  //外部文件接收（系统分享/系统打开文件）预热，尽早激活事件生产者
  ref.read(androidExternalFileReceiveProvider);
  // 通知记录开启且已授权时恢复监听，避免冷启动后通知监听链路缺失
  final notificationListener = ref.read(androidNotificationListenerProvider.notifier);
  await notificationListener.syncListeningState();
  final channel = ref.read(androidChannelProvider.notifier);
  final preferenceSettings = await ref.read(preferenceSettingsProvider.future);
  // 原生最近任务显示标记每次进程启动默认开启，需按已保存偏好回放
  await channel.showOnRecentTasks(preferenceSettings.showOnRecentTasks);
  final floatSettings = await ref.read(floatWindowSettingsProvider.future);
  final logSettings = await ref.read(logSettingsProvider.future);
  await channel.setAutoReportCrashes(logSettings.enableAutoUploadCrashLogs);
  if (floatSettings.showHistoryFloat) {
    // 缺少悬浮窗权限时不启动悬浮窗服务，交由首页启动引导提示授权
    if (await channel.checkAlertWindowPermission()) {
      await channel.showHistoryFloatWindow();
      if (floatSettings.lockHistoryFloatLoc) {
        await channel.lockHistoryFloatLoc(
          floatSettings.lockHistoryFloatLoc,
        );
      }
    } else {
      logger.warn('appStartup', 'skip history float window because overlay permission is missing');
    }
  }
  if (floatSettings.enhanceBackgroundKeepAlive) {
    await channel.showKeepAliveFloatWindow();
  }
  //截图自动复制监听，是否实际开启由同步设置 autoCopyImageAfterScreenShot 控制
  final screenshotDetector = ref.read(screenshotDetectProvider.notifier);
  screenshotDetector.startListenScreenshot();
}
