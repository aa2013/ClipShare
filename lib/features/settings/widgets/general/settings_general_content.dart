import 'package:clipshare/core/constants/platform_constants.dart';
import 'package:clipshare/core/database/app_database_provider.dart';
import 'package:clipshare/core/extensions/context_extension.dart';
import 'package:clipshare/core/extensions/ref_extension.dart';
import 'package:clipshare/core/platform/channels/android/android_channel_provider.dart';
import 'package:clipshare/core/runtime/app_state/app_state_provider.dart';
import 'package:clipshare/core/services/clipboard/clipboard_service_provider.dart';
import 'package:clipshare/core/services/permission/permission_info_provider.dart';
import 'package:clipshare/core/services/rules/rules_provider.dart';
import 'package:clipshare/core/settings/clipboard/clipboard_settings_provider.dart';
import 'package:clipshare/core/settings/material/material_effects_settings_provider.dart';
import 'package:clipshare/core/settings/notification/notification_settings_provider.dart';
import 'package:clipshare/core/settings/quick/quick_settings_provider.dart';
import 'package:clipshare/core/settings/sync/sync_settings_provider.dart';
import 'package:clipshare/features/settings/enums/settings_section.dart';
import 'package:clipshare/features/settings/widgets/android_env/android_environment_status_card.dart';
import 'package:clipshare/features/settings/widgets/android_env/clipboard_listening_way_toggle.dart';
import 'package:clipshare/features/settings/widgets/card/setting_card.dart';
import 'package:clipshare/features/settings/widgets/card/setting_card_group.dart';
import 'package:clipshare/features/settings/widgets/language_selector.dart';
import 'package:clipshare/features/settings/widgets/section/settings_icon_tile.dart';
import 'package:clipshare/features/settings/widgets/theme_mode_selector.dart';
import 'package:clipshare/l10n/l10n.dart';
import 'package:clipshare/l10n/l10n_provider.dart';
import 'package:clipshare/shared/enums/config_key.dart';
import 'package:clipshare/shared/extensions/context_extension.dart';
import 'package:clipshare/shared/extensions/number_extension.dart';
import 'package:clipshare_clipboard_listener/enums.dart';
import 'package:clipshare_ui/clipshare_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:launch_at_startup/launch_at_startup.dart';
import 'package:material_ui/material_ui.dart';
import 'package:package_info_plus/package_info_plus.dart';

/// 设置「通用」内容：Android 工作环境 + 权限提示与常用快捷开关。
///
/// 小屏概览页与宽屏「通用」导航页共用同一份内容。
class SettingsGeneralContent extends ConsumerWidget {
  /// 权限提示行跳转分区：小屏 push 分区页，宽屏切换导航项。
  final ValueChanged<SettingsSection> onSectionTap;

  const SettingsGeneralContent({
    super.key,
    required this.onSectionTap,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(appLocalizationsProvider);
    final sp = context.cSpacings;
    final permissionIssueCount = _permissionIssueCount(ref);
    final quickSettings = ref.watch(quickSettingsProvider).requireValue;
    final materialEffects = ref.watch(materialEffectsSettingsProvider).requireValue;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (isAndroid) ...[
          _buildAndroidEnvironmentCards(ref),
          SizedBox(height: sp.sp3),
        ],
        SettingCardGroup(
          showHeader: false,
          cardList: [
            // 权限异常提示行：仅在移动端存在缺失项时出现。
            SettingCard<int>(
              icon: const SettingsIconTile(icon: Icons.admin_panel_settings_outlined),
              title: Text(l10n.permissionSettingsGroupName),
              description: Text(_permissionSummaryText(ref)),
              value: permissionIssueCount,
              show: (count) => (isAndroid || isIOS) && count > 0,
              action: (_) => const Icon(Icons.chevron_right_rounded, color: Colors.blueGrey),
              onTap: () => onSectionTap(.permission),
            ),
            SettingCard<bool>(
              icon: const SettingsIconTile(icon: Icons.bolt),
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
            SettingCard<ThemeMode>(
              icon: const SettingsIconTile(icon: Icons.dark_mode_outlined),
              title: Text(l10n.commonSettingsTheme),
              value: quickSettings.appTheme,
              action: (v) => ThemeModeSelector(
                value: v,
                onChanged: (mode) async {
                  await Future.delayed(100.ms);
                  if (!context.mounted) {
                    return;
                  }
                  await _setTheme(context, ref, mode);
                },
              ),
            ),
            SettingCard<bool>(
              icon: const SettingsIconTile(icon: Icons.gradient),
              title: Text(l10n.commonSettingsGradientEffect),
              value: materialEffects.useGradient,
              action: (v) => CSwitch(
                value: v,
                onChanged: (checked) => _setMaterialEffect(ref, .useGradientEffect, checked),
              ),
            ),
            SettingCard<bool>(
              icon: const SettingsIconTile(icon: Icons.blur_on),
              title: Text(l10n.commonSettingsGlassEffect),
              value: materialEffects.useBlur,
              action: (v) => CSwitch(
                value: v,
                onChanged: (checked) => _setMaterialEffect(ref, .useBlurEffect, checked),
              ),
            ),
            SettingCard<AppLanguage>(
              icon: const SettingsIconTile(icon: Icons.public),
              title: Text(l10n.language),
              value: quickSettings.language,
              action: (v) => LanguageSelector(
                value: v,
                onChanged: (language) => _setLanguage(ref, language),
              ),
            ),
          ],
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

  /// 切换主题并同步 Android 历史悬浮窗主题；跟随系统时按当前平台亮度应用。
  Future<void> _setTheme(BuildContext context, WidgetRef ref, ThemeMode mode) async {
    final appTheme = await ref.read(appThemeProvider.future);
    if (mode == appTheme) {
      return;
    }
    if (!context.mounted) {
      return;
    }
    final db = await ref.read(appDbProvider.future);
    await db.configDao.addOrUpdate(.appTheme, mode.name);
    if (!context.mounted) {
      return;
    }
    var isDark = mode == ThemeMode.dark;
    if (mode == ThemeMode.system) {
      isDark = context.isPlatformDarkMode;
    }
    context.updateTheme(
      isDark,
      onAnimationFinish: () {
        //todo
        // final currentBg = settingsController.envStatusBgColor.value;
        // if (currentBg != null) {
        //   settingsController.envStatusBgColor.value = settingsController.warningBgColor;
        // }
      },
    );
    final androidChannel = ref.read(androidChannelProvider.notifier);
    androidChannel.setHistoryFloatThemeMode(mode);
    //todo
    // final currentBg = settingsController.envStatusBgColor.value;
    // if (currentBg != null) {
    //   settingsController.envStatusBgColor.value = settingsController.warningBgColor;
    // }
    final _ = await ref.refresh(appThemeProvider.future);
  }

  /// 持久化全局材质效果开关；返回是否写入成功，供 CSwitch 展示失败回退。
  Future<bool> _setMaterialEffect(WidgetRef ref, ConfigKey key, bool value) async {
    final configDao = ref.configDao;
    final saved = await configDao.addOrUpdate(key, value.toString());
    // 等待配置重建完成，保证根主题拿到的开关状态已更新。
    final _ = await ref.refresh(materialEffectsSettingsProvider.future);
    return saved;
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

  /// Android 剪贴板工作环境状态卡与监听方式切换。
  Widget _buildAndroidEnvironmentCards(WidgetRef ref) {
    final workingMode = ref.watch(clipboardSettingsProvider.select((state) => state.requireValue.workingMode));
    final clipboardListeningWay = ref.watch(clipboardSettingsProvider.select((state) => state.requireValue.listeningWay));
    Future<void> toggleListeningWay(ClipboardListeningWay listeningWay) async {
      // 重启监听的服务通知器在 await 之前取好，避免刷新配置构成 async gap 后再取 ref。
      final clipboardService = ref.read(clipboardProvider.notifier);
      final db = await ref.read(appDbProvider.future);
      await db.configDao.addOrUpdate(.clipboardListeningWay, listeningWay.name);
      //等待配置重新加载完成，确保按切换后的方式重启监听
      final _ = await ref.refresh(clipboardSettingsProvider.future);
      await clipboardService.restartAndroidListening();
    }

    return Column(
      children: [
        const AndroidEnvironmentStatusCard(),
        ClipboardListeningWayToggle(
          workingMode: workingMode,
          listeningWay: clipboardListeningWay,
          onSelected: toggleListeningWay,
        ),
      ],
    );
  }
}
