import 'dart:async';
import 'dart:convert';

import 'package:clipshare/core/constants/app_constants.dart';
import 'package:clipshare/core/constants/platform_constants.dart';
import 'package:clipshare/core/database/tables/history.dart';
import 'package:clipshare/core/services/clipboard/clipboard_source_provider.dart';
import 'package:clipshare/core/services/history/history_event.dart';
import 'package:clipshare/core/services/history/history_recorder_provider.dart';
import 'package:clipshare/core/settings/notification/notification_settings.dart';
import 'package:clipshare/core/settings/notification/notification_settings_provider.dart';
import 'package:clipshare/l10n/l10n.dart';
import 'package:clipshare/shared/extensions/number_extension.dart';
import 'package:clipshare/shared/extensions/string_extension.dart';
import 'package:clipshare/shared/models/dialog_actions.dart';
import 'package:clipshare/shared/utils/dialog.dart';
import 'package:clipshare/shared/utils/log.dart';
import 'package:clipshare_clipboard_listener/models/clipboard_source.dart';
import 'package:notification_listener_service/notification_event.dart';
import 'package:notification_listener_service/notification_listener_service.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'android_notification_listener_provider.g.dart';

@Riverpod(keepAlive: true)
class AndroidNotificationListenerNotifier extends _$AndroidNotificationListenerNotifier {
  static const tag = 'AndroidNotificationListenerService';
  StreamSubscription<ServiceNotificationEvent>? _listen;
  var _listening = false;
  var _showingPermissionDialog = false;
  static final _notifyHashSet = <String>{};

  Future<ClipboardSourceState> get _clipboardSourceState => ref.read(clipboardSourceProvider.future);

  ClipboardSourceNotifier get _clipboardSourceNotifier => ref.read(clipboardSourceProvider.notifier);

  Future<NotificationSettings> get _notificationSettings => ref.read(notificationSettingsProvider.future);

  HistoryRecorderNotifier get _historyRecorder => ref.read(historyRecorderProvider.notifier);

  bool get listening => _listening;

  @override
  void build() {
    ref.onDispose(stopListening);
  }

  void startListening() {
    logger.info(tag, 'start listening');
    _listen?.cancel();
    _listening = false;
    _listen = NotificationListenerService.notificationsStream.listen(_onNotifyEvent);
    _listening = true;
  }

  void stopListening() {
    logger.info(tag, 'stop listening');
    _listen?.cancel();
    _listen = null;
    _listening = false;
  }

  /// 按通知记录开关与系统授权状态同步监听，返回当前是否处于监听状态。
  ///
  /// 开启且已授权时恢复监听；关闭或未授权时停止监听；[showPermissionDialog] 为 true 且缺少授权时弹窗引导授权。
  Future<bool> syncListeningState({bool showPermissionDialog = false}) async {
    if (!isAndroid) {
      return false;
    }
    final settings = await _notificationSettings;
    if (!settings.enableRecordNotification) {
      if (_listening) {
        stopListening();
      }
      return false;
    }
    final granted = await NotificationListenerService.isPermissionGranted();
    if (granted) {
      if (!_listening) {
        startListening();
      }
      return true;
    }
    if (_listening) {
      stopListening();
    }
    if (showPermissionDialog) {
      await _showPermissionDialog();
    }
    return false;
  }

  /// 提示通知历史访问权限缺失，并引导用户前往系统设置授权。
  Future<void> _showPermissionDialog() async {
    if (_showingPermissionDialog) {
      return;
    }
    final context = navigatorKey.currentContext;
    if (context == null || !context.mounted) {
      return;
    }
    _showingPermissionDialog = true;
    try {
      final dialog = await dialogManager.tips(
        context,
        text: l10n.noNotificationRecordPermTips,
        actions: DialogActions(
          confirm: DialogAction(
            text: l10n.goAuthorize,
            onPressed: () {
              unawaited(NotificationListenerService.requestPermission());
            },
          ),
          cancel: DialogAction(
            text: l10n.notNow,
          ),
        ),
      );
      if (dialog == null) {
        return;
      }
      await dialog.future;
    } finally {
      _showingPermissionDialog = false;
    }
  }

  Future<void> _onNotifyEvent(ServiceNotificationEvent event) async {
    try {
      if (event.hasRemoved == true) {
        return;
      }
      final pkg = event.packageName;
      final title = event.title;
      final content = event.content;
      if (content?.isNullOrEmpty ?? true) {
        return;
      }
      final hash = '$pkg$title$content'.toMd5();
      if (!_notifyHashSet.add(hash)) {
        //duplicate content
        return;
      }
      Future.delayed(2.s, () => _notifyHashSet.remove(hash));
      var map = <String, String?>{};
      final hasImg = event.haveExtraPicture ?? false;

      map['pkg'] = pkg;
      map['title'] = title;
      map['content'] = content;

      if (hasImg) {
        try {
          map['img'] = base64Encode(event.extrasPicture!);
        } catch (err, stack) {
          logger.debug(tag, '$err, $stack');
        }
      }
      ClipboardSource? source;
      if (pkg != null) {
        try {
          final sourceState = await _clipboardSourceState;
          final appInfo = sourceState.getAppInfoByAppId(pkg);
          if (appInfo != null) {
            final sourceAppInfo = await _clipboardSourceNotifier.ensureAppInfoIcon(appInfo);
            await _clipboardSourceNotifier.addOrUpdate(sourceAppInfo, true);
            source = ClipboardSource(
              id: pkg,
              name: sourceAppInfo.name,
              time: null,
              iconB64: sourceAppInfo.iconB64,
            );
          } else {
            logger.warn(tag, 'not found notification source info');
          }
        } catch (err, stack) {
          // 来源解析失败不阻塞通知入库
          logger.warn(tag, 'resolve notification source failed: $err, $stack');
        }
      }
      _historyRecorder.emitRaw(
        RawHistoryEvent(
          history: simpleHistory(ref, .notification, jsonEncode(map)),
          sync: true,
          source: source,
        ),
      );
    } catch (err, stack) {
      logger.error(tag, 'error: $err, stack:$stack');
    }
  }
}
