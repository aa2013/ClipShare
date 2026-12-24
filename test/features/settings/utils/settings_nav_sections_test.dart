import 'package:clipshare/features/settings/enums/settings_section.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('通用分区可见性：Android 大屏必须显示，iOS 仅权限问题时显示，桌面与小屏隐藏', () {
    expect(
      resolveSettingsGeneralVisible(
        isSmallScreen: false,
        androidPlatform: true,
        iosPlatform: false,
        hasPermissionIssue: false,
      ),
      isTrue,
    );
    expect(
      resolveSettingsGeneralVisible(
        isSmallScreen: false,
        androidPlatform: false,
        iosPlatform: true,
        hasPermissionIssue: true,
      ),
      isTrue,
    );
    expect(
      resolveSettingsGeneralVisible(
        isSmallScreen: false,
        androidPlatform: false,
        iosPlatform: true,
        hasPermissionIssue: false,
      ),
      isFalse,
    );
    expect(
      resolveSettingsGeneralVisible(
        isSmallScreen: false,
        androidPlatform: false,
        iosPlatform: false,
        hasPermissionIssue: false,
      ),
      isFalse,
    );
    expect(
      resolveSettingsGeneralVisible(
        isSmallScreen: true,
        androidPlatform: true,
        iosPlatform: false,
        hasPermissionIssue: true,
      ),
      isFalse,
    );
  });

  test('桌面端宽屏导航不展示通用分区且首项为外观与偏好', () {
    final sections = buildSettingsNavSections();
    expect(sections, isNot(contains(SettingsSection.general)));
    expect(sections.first, SettingsSection.appearancePreference);
    expect(
      sections.where((section) => section == .appearancePreference),
      hasLength(1),
    );
  });

  test('宽屏导航排除内联承载与独立路由的分区', () {
    final sections = buildSettingsNavSections();
    // 权限由通用页权限提示行进入，规则归属小屏独立路由。
    expect(sections, isNot(contains(SettingsSection.permission)));
    expect(sections, isNot(contains(SettingsSection.rules)));
    expect(sections, contains(SettingsSection.appearancePreference));
    expect(sections.toSet().length, sections.length);
  });

  test('中转作为独立导航项紧随发现之后', () {
    final sections = buildSettingsNavSections();
    final discoveryIndex = sections.indexOf(SettingsSection.discovery);
    final forwardIndex = sections.indexOf(SettingsSection.forward);
    expect(discoveryIndex, isNonNegative);
    expect(forwardIndex, discoveryIndex + 1);
  });

  test('中转在小屏提升为概览入口并从分区列表隐藏，宽屏导航保留', () {
    expect(isSettingsSectionListVisible(SettingsSection.forward, true), isFalse);
    expect(isSettingsSectionListVisible(SettingsSection.forward, false), isTrue);
    expect(isSettingsSectionListVisible(SettingsSection.permission, true), isFalse);
  });
}
