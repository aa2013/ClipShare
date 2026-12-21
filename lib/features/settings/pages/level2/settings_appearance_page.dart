import 'package:clipshare/core/constants/platform_constants.dart';
import 'package:clipshare/core/database/app_database_provider.dart';
import 'package:clipshare/core/extensions/context_extension.dart';
import 'package:clipshare/core/extensions/ref_extension.dart';
import 'package:clipshare/core/platform/channels/android/android_channel_provider.dart';
import 'package:clipshare/core/settings/material/material_effects_settings_provider.dart';
import 'package:clipshare/core/settings/preference/preference_settings_provider.dart';
import 'package:clipshare/core/settings/quick/quick_settings_provider.dart';
import 'package:clipshare/features/settings/pages/settings_section_view_base.dart';
import 'package:clipshare/features/settings/widgets/card/setting_card.dart';
import 'package:clipshare/features/settings/widgets/card/setting_card_group.dart';
import 'package:clipshare/features/settings/widgets/card/setting_entry.dart';
import 'package:clipshare/features/settings/widgets/section/settings_icon_tile.dart';
import 'package:clipshare/features/settings/widgets/theme_mode_selector.dart';
import 'package:clipshare/l10n/l10n.dart';
import 'package:clipshare/shared/enums/config_key.dart';
import 'package:clipshare/shared/enums/tray/tray_menu_style.dart';
import 'package:clipshare/shared/extensions/context_extension.dart';
import 'package:clipshare/shared/extensions/number_extension.dart';
import 'package:clipshare_ui/clipshare_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// 设置「外观」内容：主题模式与全局材质效果开关。
class SettingsAppearancePage extends SettingsSectionView {
  const SettingsAppearancePage({
    super.key,
    super.embedded,
  }) : super(section: .appearance);

  @override
  List<Widget> buildCards(BuildContext context, WidgetRef ref) {
    return [
      SettingCardGroup(
        showHeader: false,
        cardList: buildSettingEntries(context, ref),
      ),
    ];
  }

  @override
  List<SettingEntry> buildSettingEntries(BuildContext context, WidgetRef ref) {
    final quickSettings = ref.watch(quickSettingsProvider).requireValue;
    final materialEffects = ref.watch(materialEffectsSettingsProvider).requireValue;
    final preference = ref.watch(preferenceSettingsProvider).requireValue;
    return [
      SettingCard<ThemeMode>(
        icon: const SettingsIconTile(icon: Icons.dark_mode_outlined),
        searchKeys: const [.commonSettingsTheme],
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
                ),
            ],
            onChanged: (style) => _setTrayMenuStyle(context, ref, style),
          ),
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

  /// 持久化托盘菜单样式并等待配置重建；托盘服务监听偏好变化热切换菜单挂载。
  Future<void> _setTrayMenuStyle(BuildContext context, WidgetRef ref, TrayMenuStyle style) async {
    final configDao = ref.configDao;
    await configDao.addOrUpdate(.trayMenuStyle, style.name);
    final _ = await ref.refresh(preferenceSettingsProvider.future);
  }
}
