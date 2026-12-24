import 'package:clipshare/core/constants/default_settings_constants.dart';
import 'package:clipshare/core/constants/platform_constants.dart';
import 'package:clipshare/core/database/app_database_provider.dart';
import 'package:clipshare/core/extensions/context_extension.dart';
import 'package:clipshare/core/extensions/ref_extension.dart';
import 'package:clipshare/core/platform/channels/android/android_channel_provider.dart';
import 'package:clipshare/core/platform/desktop/window/main_window_provider.dart';
import 'package:clipshare/core/settings/app_paths/app_paths_provider.dart';
import 'package:clipshare/core/settings/material/material_effects_settings_provider.dart';
import 'package:clipshare/core/settings/preference/appearance_settings_provider.dart';
import 'package:clipshare/core/settings/preference/preference_settings_provider.dart';
import 'package:clipshare/features/settings/pages/settings_section_view_base.dart';
import 'package:clipshare/features/settings/widgets/card/setting_card.dart';
import 'package:clipshare/features/settings/widgets/card/setting_card_group.dart';
import 'package:clipshare/features/settings/widgets/card/setting_entry.dart';
import 'package:clipshare/features/settings/widgets/language_selector.dart';
import 'package:clipshare/features/settings/widgets/section/settings_icon_tile.dart';
import 'package:clipshare/features/settings/widgets/theme_mode_selector.dart';
import 'package:clipshare/l10n/l10n.dart';
import 'package:clipshare/shared/enums/config_key.dart';
import 'package:clipshare/shared/enums/tray/tray_menu_style.dart';
import 'package:clipshare/shared/extensions/context_extension.dart';
import 'package:clipshare/shared/extensions/number_extension.dart';
import 'package:clipshare/shared/extensions/size_extension.dart';
import 'package:clipshare_ui/clipshare_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:launch_at_startup/launch_at_startup.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nativeapi_flutter/nativeapi_flutter.dart';
import 'package:package_info_plus/package_info_plus.dart';

/// 设置「外观与偏好」内容：外观、启动与弹窗三个设置组。
class SettingsAppearancePreferencePage extends SettingsSectionView {
  const SettingsAppearancePreferencePage({
    super.key,
    super.embedded,
  }) : super(section: .appearancePreference);

  @override
  bool get showGroupHeader => true;

  @override
  List<Widget> buildCards(BuildContext context, WidgetRef ref) {
    return [
      SettingCardGroup(
        showHeader: showGroupHeader,
        groupName: l10n.appearancePreferenceSettingsAppearanceGroupName,
        icon: Icons.palette_outlined,
        cardList: _buildAppearanceEntries(context, ref),
      ),
      SettingCardGroup(
        showHeader: showGroupHeader,
        groupName: l10n.appearancePreferenceSettingsStartupGroupName,
        icon: Icons.power_settings_new_rounded,
        cardList: _buildStartupEntries(context, ref),
      ),
      SettingCardGroup(
        showHeader: showGroupHeader,
        groupName: l10n.appearancePreferenceSettingsPopupGroupName,
        icon: Icons.window_rounded,
        cardList: _buildPopupEntries(context, ref),
      ),
    ];
  }

  @override
  List<SettingEntry> buildSettingEntries(BuildContext context, WidgetRef ref) {
    return [
      ..._buildAppearanceEntries(context, ref),
      ..._buildStartupEntries(context, ref),
      ..._buildPopupEntries(context, ref),
    ];
  }

  /// 外观组：主题、材质效果、语言、窗口尺寸与最近任务显示。
  List<SettingEntry> _buildAppearanceEntries(BuildContext context, WidgetRef ref) {
    final appTheme = ref.watch(appThemeProvider).requireValue;
    final language = ref.watch(languageProvider).requireValue;
    final materialEffects = ref.watch(materialEffectsSettingsProvider).requireValue;
    final preference = ref.watch(preferenceSettingsProvider).requireValue;
    final configDao = ref.configDao;
    return [
      SettingCard<ThemeMode>(
        icon: const SettingsIconTile(icon: Icons.dark_mode_outlined),
        searchKeys: const [.commonSettingsTheme],
        title: Text(l10n.commonSettingsTheme),
        value: appTheme,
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
        searchKeys: const [.commonSettingsGradientEffect],
        title: Text(l10n.commonSettingsGradientEffect),
        value: materialEffects.useGradient,
        action: (v) => CSwitch(
          value: v,
          onChanged: (checked) => _setMaterialEffect(ref, .useGradientEffect, checked),
        ),
      ),
      SettingCard<bool>(
        icon: const SettingsIconTile(icon: Icons.blur_on),
        searchKeys: const [.commonSettingsGlassEffect],
        title: Text(l10n.commonSettingsGlassEffect),
        value: materialEffects.useBlur,
        action: (v) => CSwitch(
          value: v,
          onChanged: (checked) => _setMaterialEffect(ref, .useBlurEffect, checked),
        ),
      ),
      // 托盘仅桌面端存在，托盘菜单样式行只在桌面端展示。
      if (isDesktop)
        SettingCard<TrayMenuStyle>(
          icon: const SettingsIconTile(icon: Icons.format_list_bulleted_rounded),
          searchKeys: const [.commonSettingsTrayMenuStyle],
          title: Text(l10n.commonSettingsTrayMenuStyle),
          value: preference.trayMenuStyle,
          tappable: false,
          action: (v) => CSelect<TrayMenuStyle>(
            value: v,
            options: [
              for (final style in TrayMenuStyle.values)
                CSelectOption(
                  value: style,
                  label: style.label,
                  icon: Icon(_trayMenuStyleIcon(style)),
                ),
            ],
            onChanged: (style) => _setTrayMenuStyle(ref, style),
          ),
        ),
      SettingCard<AppLanguage>(
        icon: const SettingsIconTile(icon: Icons.public),
        searchKeys: const [.language, .selectLanguage],
        searchAliases: [
          for (final language in AppLanguage.selectableValues) ...[
            language.label,
            language.storageValue,
          ],
        ],
        title: Text(l10n.language),
        value: language,
        action: (v) => LanguageSelector(
          value: v,
          onChanged: (value) => _setLanguage(ref, value),
        ),
      ),
      SettingCard<bool>(
        icon: const SettingsIconTile(icon: Icons.swap_horiz_rounded),
        searchKeys: const [
          .quickBarOverlayAutoWidth,
          .quickBarOverlayAutoWidthDesc,
        ],
        title: Text(l10n.quickBarOverlayAutoWidth),
        description: Text(l10n.quickBarOverlayAutoWidthDesc),
        value: preference.quickBarOverlayAutoWidth,
        action: (v) {
          return CSwitch(
            value: v,
            onChanged: (checked) async {
              await HapticFeedback.mediumImpact();
              await configDao.addOrUpdate(.quickBarOverlayAutoWidth, checked.toString());
              final _ = await ref.refresh(preferenceSettingsProvider.future);
              return true;
            },
          );
        },
        show: (v) => isMobile,
      ),
      SettingCard<bool>(
        icon: const SettingsIconTile(icon: Icons.aspect_ratio_rounded),
        searchKeys: const [
          .preferenceSettingsRememberWindowSize,
          .preferenceSettingsWindowSizeRecordValue,
          .preferenceSettingsWindowSizeDefaultValue,
        ],
        title: Text(
          l10n.preferenceSettingsRememberWindowSize,
        ),
        description: Text(
          "${preference.rememberWindowSize ? "${l10n.preferenceSettingsWindowSizeRecordValue}: ${preference.windowSize.str}，" : ""}${l10n.preferenceSettingsWindowSizeDefaultValue}: ${defaultWindowSize.str}",
        ),
        value: preference.rememberWindowSize,
        action: (v) => CSwitch(
          value: v,
          onChanged: (checked) async {
            await HapticFeedback.mediumImpact();
            await configDao.addOrUpdate(.rememberWindowSize, checked.toString());
            final window = ref.read(mainWindowProvider);
            final size = window?.size.toSize() ?? defaultWindowSize;
            await configDao.addOrUpdate(.windowSize, size.str);
            final _ = await ref.refresh(preferenceSettingsProvider.future);
            //todo linux是否有效？
            return true;
          },
        ),
        show: (v) => isWindows || isMacOS,
      ),
      SettingCard<bool>(
        icon: const SettingsIconTile(icon: Icons.layers_outlined),
        searchKeys: const [
          .showOnRecentTasks,
          .showOnRecentTasksDesc,
        ],
        title: Text(l10n.showOnRecentTasks),
        description: Text(l10n.showOnRecentTasksDesc),
        value: preference.showOnRecentTasks,
        action: (v) {
          return CSwitch(
            value: v,
            onChanged: (checked) async {
              await HapticFeedback.mediumImpact();
              final androidChannel = ref.read(androidChannelProvider.notifier);
              final applied = await androidChannel.showOnRecentTasks(checked);
              if (!applied) {
                return false;
              }
              await configDao.addOrUpdate(.showOnRecentTasks, checked.toString());
              final _ = await ref.refresh(preferenceSettingsProvider.future);
              return true;
            },
          );
        },
        show: (v) => isAndroid,
      ),
    ];
  }

  /// 启动组：开机启动与启动最小化，仅桌面端展示。
  List<SettingEntry> _buildStartupEntries(BuildContext context, WidgetRef ref) {
    final launchAtStartup = ref.watch(appLaunchAtStartupProvider).requireValue;
    final startMini = ref.watch(startMiniProvider).requireValue;
    return [
      SettingCard<bool>(
        icon: const SettingsIconTile(icon: Icons.bolt),
        searchKeys: const [.commonSettingsRunAtStartup],
        title: Text(l10n.commonSettingsRunAtStartup),
        value: launchAtStartup,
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
        value: startMini,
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
    ];
  }

  /// 弹窗组：桌面端历史弹窗位置、尺寸、关闭与粘贴行为。
  List<SettingEntry> _buildPopupEntries(BuildContext context, WidgetRef ref) {
    final preference = ref.watch(preferenceSettingsProvider).requireValue;
    final configDao = ref.configDao;
    return [
      //弹窗记住上次位置
      SettingCard<bool>(
        icon: const SettingsIconTile(icon: Icons.location_on_outlined),
        searchKeys: const [
          .preferenceSettingsRecordsDialogLocation,
          .rememberLastPos,
          .followMousePos,
        ],
        title: Text(
          l10n.preferenceSettingsRecordsDialogLocation,
        ),
        description: Text('${l10n.current}: ${preference.recordHistoryDialogPosition ? l10n.rememberLastPos : l10n.followMousePos}'),
        value: preference.recordHistoryDialogPosition,
        action: (v) => CSwitch(
          value: v,
          onChanged: (checked) async {
            await HapticFeedback.mediumImpact();
            await configDao.addOrUpdate(.recordHistoryDialogPosition, checked.toString());
            if (checked) {
              await configDao.addOrUpdate(.historyDialogPosition, '');
            }
            final _ = await ref.refresh(preferenceSettingsProvider.future);
            return true;
          },
        ),
        show: (v) => isDesktop,
      ),
      //弹窗记住上次尺寸
      SettingCard<bool>(
        icon: const SettingsIconTile(icon: Icons.crop_free_rounded),
        searchKeys: const [
          .preferenceSettingsRecordsDialogSize,
        ],
        title: Text(
          l10n.preferenceSettingsRecordsDialogSize,
        ),
        value: preference.rememberPopupWindowSize,
        action: (v) => CSwitch(
          value: v,
          onChanged: (checked) async {
            await HapticFeedback.mediumImpact();
            await configDao.addOrUpdate(.rememberPopupWindowSize, checked.toString());
            final _ = await ref.refresh(preferenceSettingsProvider.future);
            return true;
          },
        ),
        show: (v) => isDesktop,
      ),
      SettingCard<bool>(
        icon: const SettingsIconTile(icon: Icons.close_fullscreen_rounded),
        searchKeys: const [
          .preferenceSettingsAutoClosePopupOnBlurTitle,
          .preferenceSettingsAutoClosePopupOnBlurDesc,
        ],
        title: Text(l10n.preferenceSettingsAutoClosePopupOnBlurTitle),
        description: Text(l10n.preferenceSettingsAutoClosePopupOnBlurDesc),
        value: preference.autoClosePopupOnBlur,
        action: (v) => CSwitch(
          value: v,
          onChanged: (checked) async {
            await HapticFeedback.mediumImpact();
            await configDao.addOrUpdate(.autoClosePopupOnBlur, checked.toString());
            final _ = await ref.refresh(preferenceSettingsProvider.future);
            return true;
          },
        ),
        show: (v) => isDesktop,
      ),
      SettingCard<bool>(
        icon: const SettingsIconTile(icon: Icons.keyboard_alt_outlined),
        searchKeys: const [
          .closeOnSameHotKeyTitle,
          .closeOnSameHotKeyDesc,
        ],
        title: Text(l10n.closeOnSameHotKeyTitle),
        description: Text(l10n.closeOnSameHotKeyDesc),
        value: preference.closeOnSameHotKey,
        action: (v) {
          return CSwitch(
            value: v,
            onChanged: (checked) async {
              await HapticFeedback.mediumImpact();
              await configDao.addOrUpdate(.closeOnSameHotKey, checked.toString());
              final _ = await ref.refresh(preferenceSettingsProvider.future);
              return true;
            },
          );
        },
        show: (v) => isDesktop,
      ),
      SettingCard<bool>(
        icon: const SettingsIconTile(icon: Icons.touch_app_outlined),
        searchKeys: const [
          .clickToPasteTitle,
          .clickToPasteDescSingle,
          .clickToPasteDescDouble,
        ],
        title: Text(l10n.clickToPasteTitle),
        description: Text(preference.clickToPaste ? l10n.clickToPasteDescSingle : l10n.clickToPasteDescDouble),
        value: preference.clickToPaste,
        action: (v) {
          return CSwitch(
            value: v,
            onChanged: (checked) async {
              await HapticFeedback.mediumImpact();
              await configDao.addOrUpdate(.clickToPaste, checked.toString());
              final _ = await ref.refresh(preferenceSettingsProvider.future);
              return true;
            },
          );
        },
        show: (v) => isDesktop,
      ),
    ];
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

  /// 托盘菜单样式对应的下拉选项图标。
  IconData _trayMenuStyleIcon(TrayMenuStyle style) {
    switch (style) {
      case .system:
        return Icons.desktop_windows_outlined;
      case .appTheme:
        return Icons.palette_outlined;
    }
  }

  /// 持久化托盘菜单样式并等待配置重建；托盘服务监听偏好变化热切换菜单挂载。
  Future<void> _setTrayMenuStyle(WidgetRef ref, TrayMenuStyle style) async {
    final configDao = ref.configDao;
    await configDao.addOrUpdate(.trayMenuStyle, style.name);
    final _ = await ref.refresh(preferenceSettingsProvider.future);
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
    final packageInfo = await PackageInfo.fromPlatform();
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
      // 安装时会在Windows 启动目录放置快捷方式实现开机启动，关闭时一并清理，避免检测仍判定为开启。
      final appPaths = await ref.read(appPathsProvider.future);
      await deleteWindowsLaunchAtStartupShortcut(appPaths.windowsUserStartUpDirPath);
    }
    final applied = await ref.refresh(appLaunchAtStartupProvider.future);
    return applied == checked;
  }
}
