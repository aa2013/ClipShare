import 'dart:async';

import 'package:clipshare/core/constants/platform_constants.dart';
import 'package:clipshare/core/database/app_database_provider.dart';
import 'package:clipshare/core/database/dao/config_dao.dart';
import 'package:clipshare/core/extensions/context_extension.dart';
import 'package:clipshare/core/platform/channels/android/android_channel_provider.dart';
import 'package:clipshare/core/runtime/app_state/app_state_provider.dart';
import 'package:clipshare/core/services/clipboard/android_environment_status_provider.dart';
import 'package:clipshare/core/services/clipboard/clipboard_service_provider.dart';
import 'package:clipshare/core/services/permission/permission_info_provider.dart';
import 'package:clipshare/core/services/rules/rules_provider.dart';
import 'package:clipshare/core/services/transport/socket/forward/forward_server_provider.dart';
import 'package:clipshare/core/services/transport/storage/storage_provider.dart';
import 'package:clipshare/core/settings/clipboard/clipboard_settings_provider.dart';
import 'package:clipshare/core/settings/forward/forward_settings.dart';
import 'package:clipshare/core/settings/forward/forward_settings_provider.dart';
import 'package:clipshare/core/settings/notification/notification_settings_provider.dart';
import 'package:clipshare/core/settings/quick/quick_settings_provider.dart';
import 'package:clipshare/core/settings/sync/sync_settings_provider.dart';
import 'package:clipshare/features/settings/enums/settings_section.dart';
import 'package:clipshare/features/settings/utils/settings_section_view_factory.dart';
import 'package:clipshare/features/settings/widgets/android_env/android_environment_status_card.dart';
import 'package:clipshare/features/settings/widgets/android_env/clipboard_listening_way_toggle.dart';
import 'package:clipshare/features/settings/widgets/language_selector.dart';
import 'package:clipshare/features/settings/widgets/search/settings_empty_search_tile.dart';
import 'package:clipshare/features/settings/widgets/search/settings_search_field.dart';
import 'package:clipshare/features/settings/widgets/search/settings_search_result_tile.dart';
import 'package:clipshare/features/settings/widgets/section/settings_section_tile.dart';
import 'package:clipshare/features/settings/widgets/settings_overview_group.dart';
import 'package:clipshare/features/settings/widgets/theme_mode_selector.dart';
import 'package:clipshare/l10n/l10n.dart';
import 'package:clipshare/l10n/l10n_provider.dart';
import 'package:clipshare/shared/enums/config_key.dart';
import 'package:clipshare/shared/extensions/context_extension.dart';
import 'package:clipshare/shared/extensions/number_extension.dart';
import 'package:clipshare/shared/utils/consumer_wrapper.dart';
import 'package:clipshare/shared/utils/toast.dart';
import 'package:clipshare_clipboard_listener/enums.dart';
import 'package:clipshare_ui/clipshare_ui.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:launch_at_startup/launch_at_startup.dart';
import 'package:package_info_plus/package_info_plus.dart';

class SettingsOverviewPage extends ConsumerStatefulWidget {
  final ValueChanged<SettingsSection> onSectionTap;
  final ValueChanged<SettingsSearchItem>? onSearchItemTap;
  final SettingsSection? selectedSection;
  final bool embedded;

  const SettingsOverviewPage({
    super.key,
    required this.onSectionTap,
    this.onSearchItemTap,
    this.selectedSection,
    this.embedded = false,
  });

  @override
  ConsumerState<SettingsOverviewPage> createState() => _SettingsOverviewPageState();
}

class _SettingsOverviewPageState extends ConsumerState<SettingsOverviewPage> with WidgetsBindingObserver {
  final TextEditingController _searchController = TextEditingController();
  String _query = '';
  static const padding = EdgeInsets.fromLTRB(16, 4, 16, 8);

  ForwardServerNotifier get _forwardServer => ref.read(forwardServerProvider.notifier);

  StorageNotifier get _storageService => ref.read(storageProvider.notifier);

  ForwardSettings get _forwardSettings => ref.read(forwardSettingsProvider).requireValue;

  ConfigDao get _configDao => ref.read(appDbProvider).requireValue.configDao;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _searchController.addListener(() {
      setState(() {
        _query = _searchController.text;
      });
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _searchController.dispose();
    super.dispose();
  }

  /// 回到前台时复查 Android 工作环境，避免从系统授权页返回后状态滞后。
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) {
      return;
    }
    final androidEnvStatus = ref.read(androidEnvironmentStatusProvider.notifier);
    unawaited(androidEnvStatus.refresh());
  }

  @override
  Widget build(BuildContext context) {
    ref.watch(appLocalizationsProvider);
    final searching = _query.trim().isNotEmpty;
    final content = SafeArea(
      child: Column(
        children: [
          Padding(
            padding: padding,
            child: SettingsSearchField(controller: _searchController),
          ),
          Expanded(
            child: CustomScrollView(
              slivers: [
                if (!searching && isAndroid)
                  SliverPadding(
                    padding: padding,
                    sliver: SliverToBoxAdapter(
                      child: _buildAndroidEnvironmentCards(),
                    ),
                  ),
                if (!searching)
                  SliverPadding(
                    padding: padding,
                    sliver: SliverToBoxAdapter(
                      child: _buildStatusOverviewCards(),
                    ),
                  ),
                if (!searching)
                  SliverPadding(
                    padding: padding,
                    sliver: SliverToBoxAdapter(
                      child: consumerWrapper(_buildQuickSettingsCards),
                    ),
                  ),
                if (searching) buildSearchingResults(searching) else buildSections(),
              ],
            ),
          ),
        ],
      ),
    );
    if (widget.embedded) {
      return Material(
        color: Colors.transparent,
        child: content,
      );
    }
    return PopScope(
      canPop: !searching,
      onPopInvokedWithResult: (bool didPop, dynamic result) {
        if (didPop || !searching) {
          return;
        }
        _clearSearch();
      },
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: content,
      ),
    );
  }

  List<SettingsSection> getVisibleSections(BuildContext context) {
    return SettingsSection.values
        .where(
          (section) => isSettingsSectionListVisible(section, context.isCompactScreen),
        )
        .toList();
  }

  ///按当前权限和配置状态实时生成搜索结果，避免隐藏设置项仍出现在搜索中
  List<SettingsSearchItem> _buildSearchResults(BuildContext context) {
    return _buildSettingsSearchItems(context)
        .where(
          (item) => item.matches(_query) && isSettingsSectionAvailable(item.section, context.isCompactScreen),
        )
        .toList();
  }

  ///确认搜索项当前仍可见，防止权限状态刚变化时点击跳到空白设置页
  bool _isSearchItemCurrentlyVisible(
    BuildContext context,
    SettingsSearchItem item,
  ) {
    return _buildSettingsSearchItems(context).any((currentItem) {
      return currentItem.section == item.section &&
          currentItem.searchId == item.searchId &&
          isSettingsSectionAvailable(
            currentItem.section,
            context.isCompactScreen,
          );
    });
  }

  ///构建搜索结构
  Widget buildSearchingResults(bool searching) {
    final searchResults = searching ? _buildSearchResults(context) : const <SettingsSearchItem>[];
    return SliverPadding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
      sliver: Visibility(
        visible: searchResults.isEmpty,
        replacement: SliverList.separated(
          itemCount: searchResults.length,
          separatorBuilder: (_, __) => const SizedBox(height: 8),
          itemBuilder: (context, index) {
            final item = searchResults[index];
            return SettingsSearchResultTile(
              item: item,
              onTap: () => _onSearchItemTap(context, item),
            );
          },
        ),
        child: const SliverToBoxAdapter(
          child: SettingsEmptySearchTile(),
        ),
      ),
    );
  }

  ///构建一级设置项
  Widget buildSections() {
    final sections = getVisibleSections(context);
    return SliverPadding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 18),
      sliver: SliverList.separated(
        itemCount: sections.length,
        separatorBuilder: (_, __) => const SizedBox(height: 8),
        itemBuilder: (context, index) {
          final section = sections[index];
          return SettingsSectionTile(
            section: section,
            selected: widget.selectedSection == section,
            onTap: () => widget.onSectionTap(section),
          );
        },
      ),
    );
  }

  ///构建搜索项
  List<SettingsSearchItem> _buildSettingsSearchItems(BuildContext context) {
    final generatedItems = SettingsSection.values.expand((section) {
      final view = buildSettingsSectionView(section, embedded: true);
      return view?.buildSearchItems(context, ref) ?? <SettingsSearchItem>[];
    }).toList();
    return [
      ...generatedItems,
    ];
  }

  ///清除设置搜索状态，用于返回键优先退出搜索而不是关闭设置页
  void _clearSearch() {
    _searchController.clear();
    FocusManager.instance.primaryFocus?.unfocus();
  }

  void _onSearchItemTap(BuildContext context, SettingsSearchItem item) {
    if (!_isSearchItemCurrentlyVisible(context, item)) {
      setState(() {});
      return;
    }
    if (widget.onSearchItemTap != null) {
      widget.onSearchItemTap!(item);
      return;
    }
    widget.onSectionTap(item.section);
  }

  Widget _buildStatusOverviewCards() {
    final forwardSettings = ref.watch(forwardSettingsProvider).requireValue;
    final forwardServerStatus = ref.watch(appStateProvider.select((state) => state.forwardServerStatus));
    return SettingsOverviewGroup(
      children: [
        SettingsOverviewTile(
          icon: Icons.admin_panel_settings_outlined,
          title: l10n.permissionSettingsGroupName,
          subtitle: _permissionSummaryText(),
          tone: _permissionIssueCount() == 0 ? Colors.green : Colors.orange,
          trailing: const Icon(
            Icons.chevron_right_rounded,
            color: Colors.blueGrey,
          ),
          onTap: () => widget.onSectionTap(.permission),
          selected: widget.selectedSection == .permission,
          visible: (isAndroid || isIOS) && _permissionIssueCount() > 0,
        ),
        // Keep relay status visible at the top while its detailed controls live in the relay page.
        SettingsOverviewTile(
          icon: Icons.cloud_sync_outlined,
          title: l10n.forwardSettingsGroupName,
          subtitle: forwardOverviewStatusText(
            way: forwardSettings.way,
            enabled: forwardSettings.enable,
            status: forwardServerStatus,
          ),
          subtitleIcon: forwardWayIcon(forwardSettings.way),
          subtitleTooltip: forwardWayLabel(forwardSettings.way),
          tone: forwardOverviewTone(
            way: forwardSettings.way,
            enabled: forwardSettings.enable,
            status: forwardServerStatus,
          ),
          trailing: forwardSettings.way == .none
              ? const Icon(
                  Icons.chevron_right_rounded,
                  color: Colors.blueGrey,
                )
              : Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    CSwitch(
                      value: forwardSettings.enable,
                      onChanged: (checked) => _toggleForward(context, checked),
                    ),
                    const Icon(
                      Icons.chevron_right_rounded,
                      color: Colors.blueGrey,
                    ),
                  ],
                ),
          onTap: () => widget.onSectionTap(.forward),
          selected: widget.selectedSection == .forward,
        ),
      ],
    );
  }

  Widget _buildQuickSettingsCards(BuildContext context, WidgetRef ref) {
    final quickSettings = ref.watch(quickSettingsProvider).requireValue;
    return SettingsOverviewGroup(
      children: [
        SettingsOverviewTile(
          icon: Icons.power_settings_new_rounded,
          title: l10n.commonSettingsRunAtStartup,
          subtitle: '',
          tone: Colors.blueGrey,
          trailing: CSwitch(
            value: quickSettings.launchAtStartup,
            onChanged: _toggleLaunchAtStartup,
          ),
          onTap: () => {},
          visible: isDesktop,
        ),
        SettingsOverviewTile(
          icon: Icons.vertical_align_bottom_rounded,
          title: l10n.commonSettingsRunMinimize,
          subtitle: '',
          tone: Colors.blueGrey,
          trailing: CSwitch(
            value: quickSettings.startMini,
            onChanged: (v) async {
              final db = ref.read(appDbProvider).requireValue;
              await db.configDao.addOrUpdate(.startMini, v.toString());
              final _ = await ref.refresh(startMiniProvider.future);
              return true;
            },
          ),
          onTap: () => {},
          visible: isDesktop,
        ),
        SettingsOverviewTile(
          icon: _themeIcon(quickSettings.appTheme),
          title: l10n.commonSettingsTheme,
          subtitle: '',
          tone: Colors.blueGrey,
          trailing: ThemeModeSelector(
            value: quickSettings.appTheme,
            onChanged: (mode) async {
              await Future.delayed(100.ms);
              if (!context.mounted) {
                return;
              }
              await _setTheme(context, mode);
            },
          ),
        ),
        SettingsOverviewTile(
          icon: Icons.language_rounded,
          title: l10n.language,
          subtitle: '',
          tone: Colors.blueGrey,
          trailing: LanguageSelector(
            value: quickSettings.language,
            onChanged: _setLanguage,
          ),
        ),
      ],
    );
  }

  int _permissionIssueCount() {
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
      if (!permissionInfo.hasNotifyPermission) count++;
      if (!permissionInfo.hasFloatWindowPermission) count++;
      if (!permissionInfo.hasIgnoreBatteryPermission) count++;
      if (enableSmsRules && !permissionInfo.hasSmsReadPermission) count++;
      if (!permissionInfo.hasClipboardPermission) count++;
      if (!permissionInfo.hasAccessibilityPermission && sourceRecord && !ignoreAccessibility) count++;
      final hasNotificationRecordPermission = permissionInfo.hasNotificationRecordPermission;
      if ((!hasNotificationRecordPermission && enableRecordNotification) || (hasNotificationRecordPermission && !enableRecordNotification)) {
        count++;
      }
    } else if (isIOS) {
      if (!permissionInfo.hasNotifyPermission) count++;
      if (saveToPictures && !permissionInfo.hasIOSPhotosPermission) count++;
    }
    return count;
  }

  String _permissionSummaryText() {
    final count = _permissionIssueCount();
    if (count == 0) {
      return isAndroid || isIOS ? l10n.settingsOverviewPermissionNormal : l10n.none;
    }
    return l10n.settingsOverviewPermissionIssueCount(count.toString());
  }

  Future<bool> _toggleForward(BuildContext context, bool checked) async {
    final forwardWay = _forwardSettings.way;
    final useServer = forwardWay == .server;
    if (checked && useServer && _forwardSettings.serverConfig == null) {
      toast.error(
        context,
        l10n.forwardSettingsForwardEnableRequiredText,
      );
      return false;
    }
    final useWebdav = forwardWay == .webdav;
    if (checked && useWebdav && _forwardSettings.webdavConfig == null) {
      toast.error(
        context,
        l10n.forwardSettingsForwardEnableRequiredWebDAVText,
      );
      return false;
    }
    final useS3 = forwardWay == .s3;
    if (checked && useS3 && _forwardSettings.s3Config == null) {
      toast.error(
        context,
        l10n.forwardSettingsForwardEnableRequiredS3Text,
      );
      return false;
    }
    await _configDao.addOrUpdate(.enableForward, checked.toString());
    final _ = await ref.refresh(forwardSettingsProvider.future);
    if (checked) {
      if (useServer) {
        await _forwardServer.connectForwardServer(true);
      } else {
        await _storageService.start();
      }
    } else {
      if (useServer) {
        await _forwardServer.disconnectForwardServer();
      } else {
        await _storageService.stop();
      }
    }
    return true;
  }

  IconData _themeIcon(ThemeMode mode) {
    if (mode == ThemeMode.light) {
      return Icons.light_mode_outlined;
    }
    if (mode == ThemeMode.dark) {
      return Icons.dark_mode_outlined;
    }
    return Icons.brightness_auto_outlined;
  }

  /// 切换应用语言并等待配置重建完成。
  Future<void> _setLanguage(AppLanguage language) async {
    await HapticFeedback.selectionClick();
    await _configDao.addOrUpdate(.appLanguage, language.storageValue);
    final _ = await ref.refresh(languageProvider.future);
  }

  Future<void> _setTheme(BuildContext context, ThemeMode mode) async {
    final appTheme = await ref.read(appThemeProvider.future);
    if (mode == appTheme) {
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

  /// 切换开机启动并回读实际生效状态；返回是否与目标一致，供 CSwitch 展示加载与失败回退。
  Future<bool> _toggleLaunchAtStartup(bool checked) async {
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

  Widget _buildAndroidEnvironmentCards() {
    final workingMode = ref.watch(clipboardSettingsProvider.select((state) => state.requireValue.workingMode));
    final clipboardListeningWay = ref.watch(clipboardSettingsProvider.select((state) => state.requireValue.listeningWay));
    Future<void> toggleListeningWay(ClipboardListeningWay listeningWay) async {
      final db = await ref.read(appDbProvider.future);
      await db.configDao.addOrUpdate(ConfigKey.clipboardListeningWay, listeningWay.name);
      //等待配置重新加载完成，确保按切换后的方式重启监听
      final _ = await ref.refresh(clipboardSettingsProvider.future);
      final clipboardService = ref.read(clipboardProvider.notifier);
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
