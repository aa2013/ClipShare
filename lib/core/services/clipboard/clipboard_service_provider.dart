import 'dart:async';
import 'dart:io';
import 'dart:math';

import 'package:clipshare/core/constants/app_constants.dart';
import 'package:clipshare/core/constants/platform_constants.dart';
import 'package:clipshare/core/database/app_database.dart';
import 'package:clipshare/core/database/dao/config_dao.dart';
import 'package:clipshare/core/extensions/ref_extension.dart';
import 'package:clipshare/core/runtime/app_state/app_state.dart';
import 'package:clipshare/core/runtime/app_state/app_state_provider.dart';
import 'package:clipshare/core/runtime/snowflake/id_provider.dart';
import 'package:clipshare/core/platform/channels/android/android_channel_provider.dart';
import 'package:clipshare/core/services/clipboard/android_environment_status_provider.dart';
import 'package:clipshare/core/services/device/local_device_info.dart';
import 'package:clipshare/core/services/device/local_device_info_provider.dart';
import 'package:clipshare/core/services/history/history_event.dart';
import 'package:clipshare/core/services/history/history_recorder_provider.dart';
import 'package:clipshare/core/services/permission/handlers/shizuku_permission_handler.dart';
import 'package:clipshare/core/services/permission/permission_info_provider.dart';
import 'package:clipshare/core/settings/app_paths/app_paths.dart';
import 'package:clipshare/core/settings/app_paths/app_paths_provider.dart';
import 'package:clipshare/core/settings/clipboard/clipboard_settings.dart';
import 'package:clipshare/core/settings/clipboard/clipboard_settings_provider.dart';
import 'package:clipshare/l10n/l10n.dart';
import 'package:clipshare/shared/enums/history_content_type.dart';
import 'package:clipshare/shared/models/dialog_actions.dart';
import 'package:clipshare/shared/utils/dialog.dart';
import 'package:clipshare/shared/utils/file_util.dart';
import 'package:clipshare/shared/utils/log.dart';
import 'package:clipshare/shared/utils/sensitive_content_detector.dart';
import 'package:clipshare/shared/utils/snowflake.dart';
import 'package:clipshare_clipboard_listener/clipboard_manager.dart';
import 'package:clipshare_clipboard_listener/enums.dart';
import 'package:clipshare_clipboard_listener/models/clipboard_source.dart';
import 'package:clipshare_clipboard_listener/models/notification_content_config.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'clipboard_service_provider.g.dart';

/// 插件通知文案配置。
NotificationContentConfig get defaultNotificationContentConfig => NotificationContentConfig(
  errorTitle: l10n.defaultClipboardServerNotificationCfgErrorTitle,
  errorTextPrefix: l10n.defaultClipboardServerNotificationCfgErrorTextPrefix,
  stopListeningTitle: l10n.defaultClipboardServerNotificationCfgStopListeningTitle,
  stopListeningText: l10n.defaultClipboardServerNotificationCfgStopListeningText,
  serviceRunningTitle: l10n.defaultClipboardServerNotificationCfgRunningTitle,
  shizukuRunningText: l10n.defaultClipboardServerNotificationCfgShizukuRunningText,
  rootRunningText: l10n.defaultClipboardServerNotificationCfgRootRunningText,
  shizukuDisconnectedTitle: l10n.defaultClipboardServerNotificationCfgShizukuDisconnectedTitle,
  shizukuDisconnectedText: l10n.defaultClipboardServerNotificationCfgShizukuDisconnectedText,
  waitingRunningTitle: l10n.defaultClipboardServerNotificationCfgWaitingRunningTitle,
  waitingRunningText: l10n.defaultClipboardServerNotificationCfgWaitingRunningText,
);

/// 剪贴板核心服务
@Riverpod(keepAlive: true)
class ClipboardNotifier extends _$ClipboardNotifier with ClipboardListener {
  static const tag = 'ClipboardService';
  bool _initialized = false;
  bool _recoveringShizukuBinderPermission = false;
  bool _requestingShizukuFromBinder = false;
  bool _showingShizukuRequestFailedDialog = false;
  bool _excludeFormatEnabled = true;

  Snowflake get _idGenerator => ref.read(idProvider);

  ConfigDao get _configDao => ref.configDao;

  LocalDeviceInfo get _localDeviceInfo => ref.read(localDeviceInfoProvider).requireValue;

  ClipboardSettings get _clipboardSettings => ref.read(clipboardSettingsProvider).requireValue;

  AppPaths get _appPaths => ref.read(appPathsProvider).requireValue;

  AppState get _appState => ref.read(appStateProvider);

  AppStateNotifier get _appStateNotifier => ref.read(appStateProvider.notifier);

  /// Shizuku 授权引导处理器，挂接运行时「不再提示」的读取与落库。
  ShizukuPermissionHandler get _shizukuHandler => ShizukuPermissionHandler(
    ref.read(androidChannelProvider.notifier),
    readAppState: () => _appState,
    setIgnoreShizuku: _setIgnoreShizuku,
  );

  PermissionInfoNotifier get _permissionNotifier => ref.read(permissionInfoProvider.notifier);

  AndroidEnvironmentStatusNotifier get _androidEnvStatus => ref.read(androidEnvironmentStatusProvider.notifier);

  @override
  Future<void> build() async {
    if (_initialized) {
      return;
    }
    _initialized = true;
    clipboardManager.addListener(this);
    ref.onDispose(_dispose);
    if (isWindows) {
      final execDir = Directory(Platform.resolvedExecutable).parent.path;
      if (!FileUtil.testWriteable(execDir)) {
        await clipboardManager.setTempFileDir(_appPaths.documentsPath);
      }
      await clipboardManager.setExcludeFormatEnabled(_clipboardSettings.isExcludeFormat);
      _excludeFormatEnabled = _clipboardSettings.isExcludeFormat;
      _excludeFormatEnabled = await clipboardManager.isEnableExcludeFormat();
    }
    if (!isAndroid) {
      await clipboardManager.startListening();
    } else {
      await _startListeningOnAndroid(_clipboardSettings.workingMode);
    }
    ref.listen(clipboardSettingsProvider, (previous, next) {
      final settings = next.asData?.value;
      if (settings != null) {
        unawaited(applySettings(settings));
      }
    });
    return;
  }

  /// 应用剪贴板配置变更。
  ///
  /// 当前只处理 Windows 隐私格式排除开关；其他配置在下一次启动监听时读取。
  Future<void> applySettings(ClipboardSettings settings) async {
    if (!isWindows || _excludeFormatEnabled == settings.isExcludeFormat) {
      return;
    }
    await clipboardManager.setExcludeFormatEnabled(settings.isExcludeFormat);
    _excludeFormatEnabled = settings.isExcludeFormat;
  }

  /// 设置 Windows 剪贴板隐私格式排除，写入配置并等待配置重建完成。
  Future<void> setExcludeFormat(bool enabled) async {
    if (!isWindows) {
      return;
    }
    await clipboardManager.setExcludeFormatEnabled(enabled);
    _excludeFormatEnabled = enabled;
    await _configDao.addOrUpdate(.excludeFormat, enabled.toString());
    final _ = await ref.refresh(clipboardSettingsProvider.future);
  }

  /// 设置敏感内容拦截开关，写入配置并等待配置重建完成。
  Future<void> setSensitiveContentFilter(bool enabled) async {
    await _configDao.addOrUpdate(.enableSensitiveContentFilter, enabled.toString());
    final _ = await ref.refresh(clipboardSettingsProvider.future);
  }

  @override
  Future<void> onClipboardChanged(
    ClipboardContentType type,
    String content,
    ClipboardSource? source,
  ) async {
    final HistoryContentType contentType = .parse(type.name);
    if (_clipboardSettings.enableSensitiveContentFilter) {
      final isTextLike = contentType == .text || contentType == .richText || contentType == .sms;
      final check = SensitiveContentDetector.check(
        content: isTextLike ? content : '',
        sourceAppId: source?.id,
        sourceAppName: source?.name,
      );
      if (check.isSensitive) {
        logger.info(tag, 'skipped sensitive clipboard content: ${check.reason.name}');
        return;
      }
    }
    logger.debug(
      tag,
      'onChange ${SensitiveContentDetector.redactForLog(content, maxPreview: min(content.length, 200))}',
    );
    var size = content.length;
    if (contentType == .image || contentType == .file) {
      final file = File(content);
      if (await file.exists()) {
        size = await file.length();
      } else {
        size = 0;
      }
    }
    final recorder = ref.read(historyRecorderProvider.notifier);
    final event = RawHistoryEvent(
      history: History(
        id: _idGenerator.nextId(),
        uid: 0,
        time: DateTime.now().toString(),
        content: content,
        type: contentType.value,
        devId: _localDeviceInfo.baseDeviceInfo.guid,
        top: false,
        sync: false,
        size: size,
        extracted: null,
      ),
      source: source,
      sync: true,
    );
    recorder.emitRaw(event);
  }

  @override
  void onForegroundChanged(bool isSelf) {
    // 前后台变化属于历史弹窗自动关闭等 UI 行为，本服务只保留监听接口实现。
  }

  @override
  Future<void> onPermissionStatusChanged(
    EnvironmentType environment,
    bool isGranted,
  ) async {
    if (_appState.selectingWorkingMode) {
      return;
    }
    if (environment == EnvironmentType.shizuku && !isGranted) {
      final shouldShowRequestFailedDialog = _requestingShizukuFromBinder;
      _requestingShizukuFromBinder = false;
      _recoveringShizukuBinderPermission = false;
      // 授权被撤销或请求失败时只标记不可用，避免访问可能已断开的 Shizuku binder
      _androidEnvStatus.markShizukuUnavailable();
      if (shouldShowRequestFailedDialog) {
        unawaited(_showShizukuRequestFailedDialog());
      }
      logger.warn(tag, 'Shizuku permission is not granted');
      return;
    }
    if (isGranted && environment != EnvironmentType.none && environment != EnvironmentType.androidPre10) {
      await _startListeningOnAndroid(environment);
      // 提权环境就绪后补尝试无障碍自动授权，覆盖启动时 Shizuku/root 尚未授权的时序
      unawaited(_permissionNotifier.syncAccessibilityPermission());
    }
    if (environment == EnvironmentType.shizuku && isGranted) {
      _requestingShizukuFromBinder = false;
    }
    unawaited(_androidEnvStatus.refresh());
  }

  @override
  Future<void> onShizukuBinderStatusChanged(bool available) async {
    if (!isAndroid) {
      return;
    }
    await handleShizukuBinderStatusChanged(available);
  }

  /// 处理 Shizuku binder 状态变化：断开时仅标记环境不可用，恢复可用后尝试恢复授权与监听。
  Future<void> handleShizukuBinderStatusChanged(bool available) async {
    if (!available) {
      _requestingShizukuFromBinder = false;
      _recoveringShizukuBinderPermission = false;
      // binder 断开时只标记界面状态，不主动查询或请求权限，避免触发失效 binder
      _androidEnvStatus.markShizukuUnavailable();
      logger.warn(tag, 'Shizuku binder disconnected');
      return;
    }
    await _recoverShizukuAfterBinderAvailable();
  }

  /// Shizuku binder 可用后恢复授权和剪贴板监听。
  ///
  /// binder 可用不等于已经授权，因此必须先检查授权状态，再决定是否请求权限。
  Future<void> _recoverShizukuAfterBinderAvailable() async {
    if (_recoveringShizukuBinderPermission || _requestingShizukuFromBinder) {
      return;
    }
    final settings = _clipboardSettings;
    if (settings.workingMode != EnvironmentType.shizuku || _appState.ignoreShizuku || _appState.selectingWorkingMode) {
      return;
    }
    _recoveringShizukuBinderPermission = true;
    try {
      final hasPermission = await clipboardManager.checkPermission(EnvironmentType.shizuku);
      if (hasPermission) {
        await _startListeningOnAndroid(EnvironmentType.shizuku);
        await _androidEnvStatus.refresh();
        return;
      }
      _requestingShizukuFromBinder = true;
      unawaited(_showShizukuAuthorizeGuide());
    } catch (err, stack) {
      logger.error(tag, err, stack);
      _requestingShizukuFromBinder = false;
      unawaited(_showShizukuRequestFailedDialog());
      // 自动恢复异常通常代表 Shizuku 状态刚变化，避免立刻再次访问插件 API
      _androidEnvStatus.markShizukuUnavailable();
    } finally {
      _recoveringShizukuBinderPermission = false;
    }
  }

  /// 弹出 Shizuku 授权引导；取消（含选择「不再提示」）不会触发权限回调，
  /// 弹窗关闭后复位请求标记。界面尚未就绪时直接拉起原生授权。
  Future<void> _showShizukuAuthorizeGuide() async {
    final context = navigatorKey.currentContext;
    if (context == null) {
      await clipboardManager.requestPermission(EnvironmentType.shizuku);
      return;
    }
    await _shizukuHandler.request(context);
    _requestingShizukuFromBinder = false;
  }

  /// 记录「不再提示 Shizuku 权限缺失」：写库并同步运行时标记。
  Future<void> _setIgnoreShizuku(bool value) async {
    await _configDao.addOrUpdate(.ignoreShizuku, value.toString());
    _appStateNotifier.updateIgnoreShizuku(value);
  }

  /// 展示 Shizuku 自动授权失败提示；同一时间只保留一个失败弹窗。
  Future<void> _showShizukuRequestFailedDialog() async {
    if (_showingShizukuRequestFailedDialog) {
      return;
    }
    final context = navigatorKey.currentContext;
    if (context == null || !context.mounted) {
      return;
    }
    _showingShizukuRequestFailedDialog = true;
    DialogController? dialog;
    try {
      dialog = await dialogManager.tips(
        context,
        title: l10n.requestFailed,
        text: l10n.shizukuRequestFailedDialogText,
        autoDismiss: false,
        actions: DialogActions(
          confirm: DialogAction(onPressed: () => dialog?.close()),
        ),
      );
      await dialog?.future;
    } finally {
      _showingShizukuRequestFailedDialog = false;
    }
  }

  /// 使用指定工作环境启动剪贴板监听。
  ///
  /// 通知文案和监听方式均从当前配置读取，确保设置变更后的恢复流程使用最新值。
  Future<void> _startListeningOnAndroid(EnvironmentType environment) async {
    await clipboardManager.startListening(
      env: environment,
      way: _clipboardSettings.listeningWay,
      notificationContentConfig: defaultNotificationContentConfig,
    );
  }

  /// 按当前配置重启 Android 剪贴板监听。
  ///
  /// 工作环境授权变更、监听方式切换等场景都需要在旧监听失效后重新拉起，
  /// 统一走这里以保证通知文案配置与工作模式、监听方式始终来自同一份最新配置。
  Future<void> restartAndroidListening() async {
    if (!isAndroid) {
      return;
    }
    await clipboardManager.stopListening();
    await _startListeningOnAndroid(_clipboardSettings.workingMode);
  }

  /// 释放插件监听和事件流。
  void _dispose() {
    clipboardManager.removeListener(this);
  }
}
