import 'package:clipshare/core/constants/platform_constants.dart';
import 'package:clipshare/core/extensions/ref_extension.dart';
import 'package:clipshare/core/runtime/app_state/app_state_provider.dart';
import 'package:clipshare/core/services/permission/permission_info_provider.dart';
import 'package:clipshare/core/services/rules/rules_provider.dart';
import 'package:clipshare/core/settings/clipboard/clipboard_settings_provider.dart';
import 'package:clipshare/core/settings/forward/forward_server_status.dart';
import 'package:clipshare/core/settings/forward/forward_settings.dart';
import 'package:clipshare/core/settings/forward/forward_settings_provider.dart';
import 'package:clipshare/core/settings/notification/notification_settings_provider.dart';
import 'package:clipshare/core/settings/quick/quick_settings_provider.dart';
import 'package:clipshare/core/settings/sync/sync_settings_provider.dart';
import 'package:clipshare/features/settings/enums/settings_section.dart';
import 'package:clipshare/features/settings/extensions/clipboard_env_type_extension.dart';
import 'package:clipshare/features/settings/utils/forward_actions.dart';
import 'package:clipshare/features/settings/utils/forward_presentation.dart';
import 'package:clipshare/features/settings/utils/settings_text_styles.dart';
import 'package:clipshare/features/settings/widgets/card/setting_card.dart';
import 'package:clipshare/features/settings/widgets/card/setting_entry.dart';
import 'package:clipshare/features/settings/widgets/language_selector.dart';
import 'package:clipshare/features/settings/widgets/section/settings_icon_tile.dart';
import 'package:clipshare/l10n/l10n.dart';
import 'package:clipshare/shared/widgets/dot.dart';
import 'package:clipshare_ui/clipshare_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:launch_at_startup/launch_at_startup.dart';
import 'package:material_ui/material_ui.dart';
import 'package:package_info_plus/package_info_plus.dart';

/// 通用设置行分组：状态区（权限提示、中转状态）与快捷区（启动、语言）。
typedef GeneralSettingEntries = ({List<SettingEntry> status, List<SettingEntry> quick});

/// 构建「通用」页的设置行。
///
/// 小屏概览与宽屏通用页共用同一份行定义；[showForwardStatus] 只在小屏开启，
/// 因为宽屏已有独立的中转导航项。
GeneralSettingEntries buildGeneralSettingEntries(
  BuildContext context,
  WidgetRef ref, {
  required ValueChanged<SettingsSection> onSectionTap,
  bool showForwardStatus = false,
}) {
  final permissionIssueCount = _permissionIssueCount(ref);
  final quickSettings = ref.watch(quickSettingsProvider).requireValue;
  return (
    status: [
      // 权限异常提示行：仅在移动端存在缺失项时出现。
      SettingCard<int>(
        icon: const SettingsIconTile(icon: Icons.admin_panel_settings_outlined),
        searchKeys: const [.permissionSettingsGroupName],
        title: Text(l10n.permissionSettingsGroupName),
        description: Text(_permissionSummaryText(ref)),
        value: permissionIssueCount,
        show: (count) => (isAndroid || isIOS) && count > 0,
        action: (_) => const Icon(Icons.chevron_right_rounded, color: Colors.blueGrey),
        onTap: () => onSectionTap(.permission),
      ),
      if (showForwardStatus) _buildForwardCard(context, ref, onSectionTap),
    ],
    quick: [
      SettingCard<bool>(
        icon: const SettingsIconTile(icon: Icons.bolt),
        searchKeys: const [.commonSettingsRunAtStartup],
        title: Text(l10n.commonSettingsRunAtStartup),
        value: quickSettings.launchAtStartup,
        show: (_) => isDesktop,
        action: (v) => CSwitch(
          value: v,
          onChanged: (checked) => _toggleLaunchAtStartup(ref, checked),
        ),
      ),
      SettingCard<bool>(
        icon: const SettingsIconTile(icon: Icons.desktop_windows_outlined),
        searchKeys: const [.commonSettingsRunMinimize],
        title: Text(l10n.commonSettingsRunMinimize),
        value: quickSettings.startMini,
        show: (_) => isDesktop,
        action: (v) => CSwitch(
          value: v,
          onChanged: (checked) async {
            final configDao = ref.configDao;
            await configDao.addOrUpdate(.startMini, checked.toString());
            final _ = await ref.refresh(startMiniProvider.future);
            return true;
          },
        ),
      ),
      SettingCard<AppLanguage>(
        icon: const SettingsIconTile(icon: Icons.public),
        searchKeys: const [.language, .selectLanguage],
        title: Text(l10n.language),
        value: quickSettings.language,
        action: (v) => LanguageSelector(
          value: v,
          onChanged: (language) => _setLanguage(ref, language),
        ),
      ),
    ],
  );
}

/// 通用页的可搜索项：与设置行同源，平台与配置显隐保持一致。
List<SettingsSearchItem> buildGeneralSettingSearchItems(BuildContext context, WidgetRef ref) {
  final entries = buildGeneralSettingEntries(
    context,
    ref,
    onSectionTap: (_) {},
  );
  final items = <SettingsSearchItem>[
    for (final entry in [...entries.status, ...entries.quick])
      if (entry.visible && (entry.searchKeys.isNotEmpty || entry.searchAliases.isNotEmpty))
        SettingsSearchItem(
          section: .general,
          searchId: entry.searchId,
          searchKeys: entry.searchKeys,
          searchAliases: entry.searchAliases,
        ),
  ];
  // Android 监听方式只存在于概览的环境卡区域，没有独立设置行可定位。
  if (isAndroid) {
    final workingMode = ref.watch(clipboardSettingsProvider.select((state) => state.requireValue.workingMode));
    if (workingMode.showListeningWay) {
      items.add(
        const SettingsSearchItem(section: .general, searchKeys: [.clipboardListeningWay]),
      );
    }
  }
  return items;
}

/// 概览中转入口：展示当前状态与启用开关，点击进入中转二级页。
SettingCard<ForwardSettings> _buildForwardCard(
  BuildContext context,
  WidgetRef ref,
  ValueChanged<SettingsSection> onSectionTap,
) {
  final forwardSettings = ref.watch(forwardSettingsProvider).requireValue;
  final forwardServerStatus = ref.watch(appStateProvider.select((state) => state.forwardServerStatus));
  return SettingCard<ForwardSettings>(
    icon: const SettingsIconTile(icon: Icons.cloud_sync_outlined),
    title: Text(l10n.forwardSettingsGroupName),
    description: _buildForwardStatus(context, forwardSettings, forwardServerStatus),
    value: forwardSettings,
    action: (settings) => Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (settings.way != .none)
          CSwitch(
            value: settings.enable,
            onChanged: (checked) async {
              await HapticFeedback.mediumImpact();
              if (!context.mounted) {
                return false;
              }
              return setForwardEnabled(context, ref, settings, checked);
            },
          ),
        const Icon(Icons.chevron_right_rounded, color: Colors.blueGrey),
      ],
    ),
    onTap: () => onSectionTap(.forward),
  );
}

/// 中转状态行：状态色点 + 方式图标 + 状态文字。
Widget _buildForwardStatus(
  BuildContext context,
  ForwardSettings settings,
  ForwardServerStatus status,
) {
  final color = forwardOverviewStatusColor(
    way: settings.way,
    enabled: settings.enable,
    status: status,
  );
  final text = forwardOverviewStatusText(
    way: settings.way,
    enabled: settings.enable,
    status: status,
  );
  return Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Dot(
        radius: 5,
        color: color,
      ),
      const SizedBox(width: 5),
      CTooltip(
        message: forwardWayLabel(settings.way),
        child: Icon(
          forwardWayIcon(settings.way),
          size: 14,
          color: SettingsTextStyles.subtitleIconColor(context),
        ),
      ),
      const SizedBox(width: 5),
      Flexible(
        child: Text(
          text,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      ),
    ],
  );
}

/// 统计当前平台需要处理的权限项数量，用于权限提示行的显隐与摘要。
int _permissionIssueCount(WidgetRef ref) {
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

/// 权限提示行摘要：正常提示或待处理项数量。
String _permissionSummaryText(WidgetRef ref) {
  final count = _permissionIssueCount(ref);
  if (count == 0) {
    return isAndroid || isIOS ? l10n.settingsOverviewPermissionNormal : l10n.none;
  }
  return l10n.settingsOverviewPermissionIssueCount(count.toString());
}

/// 切换应用语言并等待配置重建完成。
Future<void> _setLanguage(WidgetRef ref, AppLanguage language) async {
  final configDao = ref.configDao;
  await HapticFeedback.selectionClick();
  await configDao.addOrUpdate(.appLanguage, language.storageValue);
  final _ = await ref.refresh(languageProvider.future);
}

/// 切换开机启动并回读实际生效状态；返回是否与目标一致，供 CSwitch 展示加载与失败回退。
Future<bool> _toggleLaunchAtStartup(WidgetRef ref, bool checked) async {
  PackageInfo packageInfo = await PackageInfo.fromPlatform();
  final appName = packageInfo.appName;
  final appPath = startupExecutablePath;
  launchAtStartup.setup(
    appName: appName,
    appPath: appPath,
  );
  if (checked) {
    await launchAtStartup.enable();
  } else {
    await launchAtStartup.disable();
  }
  final applied = await ref.refresh(appLaunchAtStartupProvider.future);
  return applied == checked;
}
