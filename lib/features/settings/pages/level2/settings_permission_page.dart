import 'package:clipshare/core/constants/platform_constants.dart';
import 'package:clipshare/core/runtime/app_state/app_state_provider.dart';
import 'package:clipshare/core/services/permission/permission_handler_facade.dart';
import 'package:clipshare/core/services/permission/permission_info_provider.dart';
import 'package:clipshare/core/services/rules/rules_provider.dart';
import 'package:clipshare/core/settings/clipboard/clipboard_settings_provider.dart';
import 'package:clipshare/core/settings/notification/notification_settings_provider.dart';
import 'package:clipshare/core/settings/sync/sync_settings_provider.dart';
import 'package:clipshare/features/settings/enums/settings_search_key.dart';
import 'package:clipshare/features/settings/enums/settings_section.dart';
import 'package:clipshare/features/settings/widgets/card/setting_card.dart';
import 'package:clipshare/features/settings/widgets/card/setting_card_group.dart';
import 'package:clipshare/features/settings/widgets/card/setting_entry.dart';
import 'package:clipshare/l10n/l10n.dart';
import 'package:clipshare/shared/extensions/number_extension.dart';
import 'package:clipshare/shared/utils/dialog.dart';
import 'package:clipshare/shared/utils/log.dart';
import 'package:clipshare/shared/utils/snackbar.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:notification_listener_service/notification_listener_service.dart';

import '../settings_section_view_base.dart';

class SettingsPermissionPage extends SettingsSectionView {
  static const tag = 'SettingsPermissionPage';
  const SettingsPermissionPage({super.key, super.embedded}) : super(section: SettingsSection.permission);

  @override
  List<Widget> buildCards(BuildContext context, WidgetRef ref) {
    return [
      SettingCardGroup(
        showHeader: showGroupHeader,
        groupName: l10n.permissionSettingsGroupName,
        icon: const Icon(Icons.admin_panel_settings),
        cardList: buildSettingEntries(context, ref),
      ),
    ];
  }

  @override
  List<SettingEntry> buildSettingEntries(BuildContext context, WidgetRef ref) {
    var permissionInfo = ref.watch(permissionInfoProvider).requireValue;
    final permissionHandler = ref.watch(permissionInfoProvider.notifier);
    final enableRecordNotification = ref.watch(notificationSettingsProvider.select((state) => state.requireValue.enableRecordNotification));
    //短信权限只在启用短信规则后才有意义，规则状态实时订阅，避免使用旧的权限快照
    final enableSmsRules = ref.watch(rulesExecutorProvider.select((state) => state.requireValue.enableSmsSync));
    //iOS 相册权限只服务于保存图片到相册功能
    final saveToPictures = ref.watch(syncSettingsProvider.select((state) => state.requireValue.saveToPictures));
    final clipboardSettings = ref.watch(clipboardSettingsProvider).requireValue;
    final workingMode = clipboardSettings.workingMode;
    final ignoreAccessibility = ref.watch(appStateProvider.select((state) => state.ignoreAccessibility));
    return [
      SettingCard(
        searchKeys: const [
          SettingsSearchKey.permissionSettingsNotificationTitle,
          SettingsSearchKey.permissionSettingsNotificationDesc,
        ],
        title: Text(l10n.permissionSettingsNotificationTitle),
        description: isAndroid ? Text(l10n.permissionSettingsNotificationDesc) : null,
        value: permissionInfo.hasNotifyPermission,
        action: (val) => Icon(
          val ? Icons.check_circle : Icons.help,
          color: val ? Colors.green : Colors.orange,
        ),
        show: (v) => (isAndroid || isIOS) && !v,
        onTap: () {
          if (!permissionInfo.hasNotifyPermission) {
            if (isIOS) {
              openAppSettings();
            } else {
              permissionHandler.requestNotificationPermission(context);
            }
          }
        },
      ),
      SettingCard(
        searchKeys: const [
          SettingsSearchKey.permissionSettingsFloatTitle,
          SettingsSearchKey.permissionSettingsFloatDesc,
        ],
        title: Text(l10n.permissionSettingsFloatTitle),
        description: Text(l10n.permissionSettingsFloatDesc),
        value: permissionInfo.hasFloatWindowPermission,
        action: (val) => Icon(
          val ? Icons.check_circle : Icons.help,
          color: val ? Colors.green : Colors.orange,
        ),
        show: (v) => isAndroid && !v,
        onTap: () {
          if (!permissionInfo.hasFloatWindowPermission) {
            permissionHandler.requestFloatWindowPermission(context);
          }
        },
      ),
      SettingCard(
        searchKeys: const [
          SettingsSearchKey.permissionSettingsBatteryOptimiseTitle,
          SettingsSearchKey.permissionSettingsBatteryOptimiseDesc,
        ],
        title: Text(l10n.permissionSettingsBatteryOptimiseTitle),
        description: Text(l10n.permissionSettingsBatteryOptimiseDesc),
        value: permissionInfo.hasIgnoreBatteryPermission,
        action: (val) => Icon(
          val ? Icons.check_circle : Icons.help,
          color: val ? Colors.green : Colors.orange,
        ),
        show: (v) => isAndroid && !v,
        onTap: () {
          if (!permissionInfo.hasIgnoreBatteryPermission) {
            permissionHandler.requestIgnoreBatteryPermission(context);
          }
        },
      ),
      SettingCard(
        searchKeys: const [
          SettingsSearchKey.permissionSettingsSmsTitle,
          SettingsSearchKey.permissionSettingsSmsDesc,
        ],
        title: Text(l10n.permissionSettingsSmsTitle),
        description: Text(l10n.permissionSettingsSmsDesc),
        value: permissionInfo.hasSmsReadPermission,
        action: (val) => Icon(
          val ? Icons.check_circle : Icons.help,
          color: val ? Colors.green : Colors.orange,
        ),
        show: (v) => isAndroid && enableSmsRules && !v,
        onTap: () async {
          await permissionHandler.requestSmsPermission(context);
          //授权结束后由规则执行器复查权限与规则，满足条件才启动短信监听
          final rulesExecutor = ref.read(rulesExecutorProvider.notifier);
          await rulesExecutor.ensureSmsSyncReady();
          //刷新权限快照，驱动卡片显隐
          final _ = await ref.refresh(permissionInfoProvider.future);
        },
      ),
      SettingCard(
        searchKeys: const [
          SettingsSearchKey.permissionSettingsAccessibilityTitle,
          SettingsSearchKey.permissionSettingsAccessibilityDesc,
        ],
        title: Text(l10n.permissionSettingsAccessibilityTitle),
        description: Text(l10n.permissionSettingsAccessibilityDesc),
        value: !permissionInfo.hasAccessibilityPermission && clipboardSettings.sourceRecord && !ignoreAccessibility,
        action: (val) => const Icon(
          Icons.help,
          color: Colors.orange,
        ),
        show: (v) => isAndroid && v,
        onTap: () async {
          try {
            await permissionHandler.requestAccessibilityPermission(context);
            if (!context.mounted) {
              return;
            }
            //自动写入 secure settings 后系统服务列表可能稍后才同步，等待后再刷新判定
            await Future.delayed(1.s);
            if (!context.mounted) {
              return;
            }
            final permissionInfo = await ref.refresh(permissionInfoProvider.future);
            if (!context.mounted) {
              return;
            }
            // 自动授权无需离开页面，通过结果提示反馈已生效的权限。
            if (permissionInfo.hasAccessibilityPermission) {
              snackbar.success(context, l10n.requestSuccess);
            }
          } catch (err, stack) {
            logger.error(tag, err, stack);
            if (context.mounted) {
              snackbar.warn(context, l10n.requestFailed);
            }
          }
        },
      ),
      SettingCard(
        searchKeys: const [
          SettingsSearchKey.permissionSettingsNotificationRecordTitle,
          SettingsSearchKey.permissionSettingsNotificationRecordDesc,
        ],
        title: Text(l10n.permissionSettingsNotificationRecordTitle),
        description: Text(l10n.permissionSettingsNotificationRecordDesc),
        value: (!permissionInfo.hasNotificationRecordPermission && enableRecordNotification) || (permissionInfo.hasNotificationRecordPermission && !enableRecordNotification),
        action: (val) => const Icon(
          Icons.help,
          color: Colors.orange,
        ),
        show: (v) => isAndroid && v,
        onTap: () {
          NotificationListenerService.requestPermission();
        },
      ),
      SettingCard(
        searchKeys: const [
          SettingsSearchKey.permissionSettingsIOSPhotosTitle,
          SettingsSearchKey.permissionSettingsIOSPhotosDesc,
        ],
        title: Text(l10n.permissionSettingsIOSPhotosTitle),
        description: Text(l10n.permissionSettingsIOSPhotosDesc),
        value: permissionInfo.hasIOSPhotosPermission,
        action: (val) => Icon(
          val ? Icons.check_circle : Icons.help,
          color: val ? Colors.green : Colors.orange,
        ),
        show: (v) => isIOS && saveToPictures && !v,
        onTap: () {
          if (!permissionInfo.hasIOSPhotosPermission) {
            permissionHandler.requestIosPhotosPermission(context);
          }
        },
      ),
      SettingCard(
        searchKeys: const [
          SettingsSearchKey.permissionSettingsClipboardTitle,
          SettingsSearchKey.permissionSettingsClipboardDesc,
        ],
        title: Text(l10n.permissionSettingsClipboardTitle),
        description: Text(l10n.permissionSettingsClipboardDesc),
        value: permissionInfo.hasClipboardPermission,
        action: (val) => const Icon(
          Icons.help,
          color: Colors.orange,
        ),
        show: (v) => isAndroid && !v,
        onTap: () async {
          final isValidWorkingMode = workingMode == .shizuku || workingMode == .root;
          if (!isValidWorkingMode) {
            await dialogManager.tips(context, text: l10n.clipboardPermissionRequestFailed);
            return;
          } else {
            try {
              await permissionHandler.requestClipboardPermission(context);
              await Future.delayed(1.s);
              permissionInfo = await ref.refresh(permissionInfoProvider.future);
              final hasPermission = permissionInfo.hasClipboardPermission;
              if (context.mounted) {
                if (hasPermission) {
                  snackbar.success(context, l10n.requestSuccess);
                } else {
                  snackbar.warn(context, l10n.requestFailed);
                }
              }
            } catch (err, stack) {
              logger.error(tag, err, stack);
              if (context.mounted) {
                await dialogManager.tips(context, text: '$err,$stack', title: l10n.requestFailed);
              }
            }
          }
        },
      ),
    ];
  }
}
