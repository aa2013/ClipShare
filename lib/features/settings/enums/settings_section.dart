import 'package:clipshare/core/constants/platform_constants.dart';
import 'package:clipshare/features/settings/enums/settings_search_key.dart';
import 'package:clipshare/l10n/l10n.dart';
import 'package:material_ui/material_ui.dart';

enum SettingsSection {
  general(icon: Icons.space_dashboard_outlined),
  language(icon: Icons.language_rounded),
  // 外观分区承载主题与视觉效果，排在偏好之前。
  appearance(icon: Icons.palette_outlined),
  preference(icon: Icons.tune),
  notification(icon: Icons.notifications_active_outlined),
  clipboard(icon: Icons.content_paste_search_rounded),
  permission(icon: Icons.admin_panel_settings_outlined),
  floatWindow(icon: Icons.picture_in_picture_alt_rounded),
  discovery(icon: Icons.hub_rounded),
  forward(icon: Icons.cloud_sync_outlined),
  security(icon: Icons.security_rounded),
  hotKey(icon: Icons.keyboard_alt_outlined),
  sync(icon: Icons.sync_rounded),
  // 清理数据独立成设置分区，顺序位于同步与备份恢复之间。
  dataCleanup(icon: Icons.cleaning_services_outlined),
  rules(
    icon: Icons.rule_folder_outlined,
    opensSecondaryPage: false,
  ),
  backup(icon: Icons.settings_backup_restore_rounded),
  statistics(icon: Icons.bar_chart_rounded),
  log(icon: Icons.bug_report_outlined),
  aboutLog(icon: Icons.info_outline);

  final IconData icon;
  final bool opensSecondaryPage;

  const SettingsSection({
    required this.icon,
    this.opensSecondaryPage = true,
  });

  /// 从路由 path 参数安全解析分区；缺失或未知值回退偏好分区。
  ///
  /// 值来自 URL（如 /settingsSection/appearance），可能是拼错或过期的名称，
  /// 不能用 values.byName（未知值抛异常）。
  static SettingsSection fromRouteName(String? name) {
    if (name == null) {
      return .preference;
    }
    for (final value in values) {
      if (value.name == name) {
        return value;
      }
    }
    return .preference;
  }

  /// 当前语言下的分区标题。
  String get title => switch (this) {
    .general => l10n.settingsSectionGeneral,
    .language => l10n.language,
    .preference => l10n.preference,
    .appearance => l10n.appearance,
    .notification => l10n.notification,
    .clipboard => l10n.clipboardSettingsGroupName,
    .permission => l10n.permissionSettingsGroupName,
    .floatWindow => l10n.floatWindow,
    .discovery => l10n.discoveringSettingsGroupName,
    .forward => l10n.forwardSettingsGroupName,
    .security => l10n.securitySettingsGroupName,
    .hotKey => l10n.hotKeySettingsGroupName,
    .sync => l10n.syncSettingsGroupName,
    .dataCleanup => l10n.dataCleanup,
    .rules => l10n.rulesManagement,
    .backup => l10n.backupRestore,
    .statistics => l10n.statisticsSettingsGroupName,
    .log => l10n.logSettingsGroupName,
    .aboutLog => l10n.about,
  };

  /// 当前语言下的分区副标题；无副标题的分区返回空串。
  String get subtitle => switch (this) {
    .general => '',
    .language => l10n.settingsSectionLanguageSubtitle,
    .preference => l10n.settingsSectionPreferenceSubtitle,
    .appearance => l10n.settingsSectionAppearanceSubtitle,
    .notification => l10n.settingsSectionNotificationSubtitle,
    .clipboard => l10n.settingsSectionClipboardSubtitle,
    .permission => l10n.settingsSectionPermissionSubtitle,
    .floatWindow => l10n.settingsSectionFloatWindowSubtitle,
    .discovery => l10n.settingsSectionDiscoverySubtitle,
    .forward => l10n.settingsSectionForwardSubtitle,
    .security => l10n.settingsSectionSecuritySubtitle,
    .hotKey => l10n.settingsSectionHotKeySubtitle,
    .sync => l10n.settingsSectionSyncSubtitle,
    .dataCleanup => l10n.settingsSectionDataCleanupSubtitle,
    .rules => l10n.settingsSectionRulesSubtitle,
    .backup => l10n.settingsSectionBackupSubtitle,
    .statistics => l10n.settingsSectionStatisticsSubtitle,
    .log => '',
    .aboutLog => l10n.settingsSectionAboutLogSubtitle,
  };
}
class SettingsSearchItem {
  final SettingsSection section;
  final List<SettingsSearchKey> searchKeys;
  final List<String> searchAliases;
  final String searchId;

  const SettingsSearchItem({
    required this.section,
    this.searchKeys = const [],
    this.searchAliases = const [],
    this.searchId = '',
  });

  String get title {
    if (searchKeys.isNotEmpty) {
      return searchKeys.first.text;
    }
    if (searchAliases.isNotEmpty) {
      return searchAliases.first;
    }
    return section.title;
  }

  String get subtitle => section.title;

  bool matches(String query) {
    final normalized = query.trim().toLowerCase();
    if (normalized.isEmpty) {
      return false;
    }
    return [
      title,
      subtitle,
      section.subtitle,
      ...searchKeys.skip(1).map((key) => key.text),
      ...searchAliases,
    ].any((text) => text.toLowerCase().contains(normalized));
  }
}

bool isSettingsSectionListVisible(SettingsSection section, bool isSmallScreen) {
  // 通用页内容在小屏概览顶部内联展示，不再作为可跳转分区列入列表。
  if (section == .general) {
    return false;
  }
  if (section == .language || section == .permission) {
    return false;
  }
  // 小屏把中转提升为概览顶部状态入口，列表不再重复展示；宽屏仍保留独立导航项。
  if (section == .forward) {
    return !isSmallScreen;
  }
  return isSettingsSectionAvailable(section, isSmallScreen);
}

bool isSettingsSectionAvailable(SettingsSection section, bool isSmallScreen) {
  if (section == .floatWindow) {
    return isAndroid || isIOS;
  }
  if (section == .permission) {
    return isAndroid || isIOS;
  }
  if (section == .hotKey) {
    return isDesktop;
  }
  if (section == .rules) {
    return isSmallScreen;
  }
  return true;
}
