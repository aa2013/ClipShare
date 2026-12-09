import 'package:clipshare/features/settings/enums/settings_section.dart';

/// 宽屏设置导航项：通用页固定首位，其余按分区枚举顺序取当前平台可用项。
List<SettingsSection> buildSettingsNavSections() {
  return [
    .general,
    ...SettingsSection.values.where((section) => isSettingsSectionListVisible(section, false)),
  ];
}
