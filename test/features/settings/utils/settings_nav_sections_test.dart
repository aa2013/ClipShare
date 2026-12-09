import 'package:clipshare/features/settings/enums/settings_section.dart';
import 'package:clipshare/features/settings/utils/settings_nav_sections.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('宽屏导航首项为通用且不重复', () {
    final sections = buildSettingsNavSections();
    expect(sections.first, SettingsSection.general);
    expect(
      sections.where((section) => section == .general),
      hasLength(1),
    );
  });

  test('宽屏导航排除内联承载与独立路由的分区', () {
    final sections = buildSettingsNavSections();
    // 语言由通用页内联承载，权限由通用页权限提示行进入，规则归属小屏独立路由。
    expect(sections, isNot(contains(SettingsSection.language)));
    expect(sections, isNot(contains(SettingsSection.permission)));
    expect(sections, isNot(contains(SettingsSection.rules)));
    expect(sections, contains(SettingsSection.preference));
    expect(sections.toSet().length, sections.length);
  });

  test('中转作为独立导航项紧随发现之后', () {
    final sections = buildSettingsNavSections();
    final discoveryIndex = sections.indexOf(SettingsSection.discovery);
    final forwardIndex = sections.indexOf(SettingsSection.forward);
    expect(discoveryIndex, isNonNegative);
    expect(forwardIndex, discoveryIndex + 1);
  });

  test('中转在小屏分区列表同样可见，语言与权限仍由通用区承载', () {
    expect(isSettingsSectionListVisible(SettingsSection.forward, true), isTrue);
    expect(isSettingsSectionListVisible(SettingsSection.language, true), isFalse);
    expect(isSettingsSectionListVisible(SettingsSection.permission, true), isFalse);
  });
}
