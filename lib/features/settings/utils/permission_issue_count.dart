import 'package:clipshare/core/constants/platform_constants.dart';
import 'package:clipshare/core/runtime/app_state/app_state_provider.dart';
import 'package:clipshare/core/services/permission/permission_info_provider.dart';
import 'package:clipshare/core/services/rules/rules_provider.dart';
import 'package:clipshare/core/settings/clipboard/clipboard_settings_provider.dart';
import 'package:clipshare/core/settings/notification/notification_settings_provider.dart';
import 'package:clipshare/core/settings/sync/sync_settings_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// 统计当前平台需要处理的权限项数量。
///
/// 供通用页权限提示行的显隐与摘要复用，同时用于判定 iOS 大屏是否存在需要展示的权限问题。
int countGeneralPermissionIssues(WidgetRef ref) {
  final permissionInfo = ref.watch(permissionInfoProvider).value;
  if (permissionInfo == null) {
    return 0;
  }
  final sourceRecord = ref.watch(clipboardSettingsProvider.select((state) => state.requireValue.sourceRecord));
  final ignoreAccessibility = ref.watch(appStateProvider.select((state) => state.ignoreAccessibility));
  final enableRecordNotification = ref.watch(notificationSettingsProvider.select((state) => state.requireValue.enableRecordNotification));
  //短信权限只在启用短信规则后才有意义，规则状态实时订阅，避免使用旧的权限快照
  final enableSmsRules = ref.watch(rulesExecutorProvider.select((state) => state.value?.enableSmsSync ?? false));
  //iOS 相册权限只服务于保存图片到相册功能
  final saveToPictures = ref.watch(syncSettingsProvider.select((state) => state.requireValue.saveToPictures));
  var count = 0;
  if (isAndroid) {
    if (!permissionInfo.hasNotifyPermission) {
      count++;
    }
    if (!permissionInfo.hasFloatWindowPermission) {
      count++;
    }
    if (!permissionInfo.hasIgnoreBatteryPermission) {
      count++;
    }
    if (enableSmsRules && !permissionInfo.hasSmsReadPermission) {
      count++;
    }
    if (!permissionInfo.hasClipboardPermission) {
      count++;
    }
    if (!permissionInfo.hasAccessibilityPermission && sourceRecord && !ignoreAccessibility) {
      count++;
    }
    final hasNotificationRecordPermission = permissionInfo.hasNotificationRecordPermission;
    if ((!hasNotificationRecordPermission && enableRecordNotification) || (hasNotificationRecordPermission && !enableRecordNotification)) {
      count++;
    }
  } else if (isIOS) {
    if (!permissionInfo.hasNotifyPermission) {
      count++;
    }
    if (saveToPictures && !permissionInfo.hasIOSPhotosPermission) {
      count++;
    }
  }
  return count;
}
