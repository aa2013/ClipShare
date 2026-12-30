import 'package:clipshare/core/constants/app_constants.dart';
import 'package:clipshare/core/constants/url_constants.dart';
import 'package:clipshare/core/extensions/ref_extension.dart';
import 'package:clipshare/core/services/device/local_device_info_provider.dart';
import 'package:clipshare/core/settings/app_update/app_update_settings_provider.dart';
import 'package:clipshare/features/home/providers/drawer_provider.dart';
import 'package:clipshare/features/licenses/pages/licenses_page.dart';
import 'package:clipshare/features/settings/enums/settings_search_key.dart';
import 'package:clipshare/features/settings/pages/level2/settings_help_page.dart';
import 'package:clipshare/features/settings/pages/settings_section_view_base.dart';
import 'package:clipshare/features/settings/widgets/card/setting_card.dart';
import 'package:clipshare/features/settings/widgets/card/setting_card_group.dart';
import 'package:clipshare/features/settings/widgets/card/setting_entry.dart';
import 'package:clipshare/features/settings/widgets/check_update_button.dart';
import 'package:clipshare/features/settings/widgets/section/settings_icon_tile.dart';
import 'package:clipshare/l10n/l10n.dart';
import 'package:clipshare/routing/app_routes.dart';
import 'package:clipshare/shared/constants/version_constants.dart';
import 'package:clipshare/shared/extensions/context_extension.dart';
import 'package:clipshare/shared/extensions/string_extension.dart';
import 'package:clipshare/shared/widgets/app_version_label.dart';
import 'package:clipshare/shared/widgets/base/sub_page_scope.dart';
import 'package:clipshare_ui/clipshare_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_material_design_icons/flutter_material_design_icons.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:simple_icons/simple_icons.dart';

class SettingsAboutPage extends SettingsSectionView {
  const SettingsAboutPage({super.key, super.embedded}) : super(section: .aboutLog);

  @override
  List<Widget> buildCards(BuildContext context, WidgetRef ref) {
    return [
      SettingCardGroup(
        showHeader: false,
        cardList: _buildAboutEntries(context, ref),
      ),
      const SizedBox(height: 12),
      _buildSocialLinks(context),
    ];
  }

  @override
  List<SettingEntry> buildSettingEntries(BuildContext context, WidgetRef ref) {
    return [
      ..._buildAboutEntries(context, ref),
      // 底部社交图标行无独立设置行，单独提供搜索索引。
      const _AboutSocialLinkEntry(searchKeys: [.aboutPageJoinQQGroupItemName]),
      const _AboutSocialLinkEntry(searchKeys: [.aboutPageWebsiteItemName]),
      const _AboutSocialLinkEntry(searchAliases: ['GitHub', 'Github']),
    ];
  }

  /// 关于页设置行：软件版本、数据库版本、开源许可与帮助入口。
  List<SettingEntry> _buildAboutEntries(BuildContext context, WidgetRef ref) {
    final appVersion = ref.watch(localDeviceInfoProvider).requireValue.appVersion;
    final dbVersion = ref.appDb.schemaVersion;
    final checkBetaUpdate = ref.watch(appUpdateSettingsProvider).requireValue.checkBetaUpdate;
    final configDao = ref.configDao;
    final appVersionText = betaInfo.enabled ? betaInfo.toString() : appVersion.toString();
    return [
      SettingCard(
        icon: const SettingsIconTile(icon: Icons.info_outline),
        searchKeys: const [.aboutPageVersionItemName],
        title: Row(
          children: [
            Text(l10n.aboutPageVersionItemName),
            if (betaInfo.enabled) ...[
              const SizedBox(width: 4),
              const AppBetaBadge(),
            ],
          ],
        ),
        description: Text(appVersionText),
        value: null,
        action: (_) => const CheckUpdateButton(),
      ),
      SettingCard<bool>(
        icon: const SettingsIconTile(icon: MdiIcons.flaskOutline),
        searchKeys: const [.checkBetaUpdate, .checkBetaUpdateDesc],
        title: Text(l10n.checkBetaUpdate),
        description: Text(l10n.checkBetaUpdateDesc),
        value: checkBetaUpdate,
        action: (v) => CSwitch(
          value: v,
          onChanged: (checked) async {
            await HapticFeedback.mediumImpact();
            await configDao.addOrUpdate(.checkBetaUpdate, checked.toString());
            final _ = await ref.refresh(appUpdateSettingsProvider.future);
            return true;
          },
        ),
      ),
      SettingCard(
        icon: const SettingsIconTile(icon: MdiIcons.databaseOutline),
        searchKeys: const [
          .aboutPageDatabaseVersionItemName,
          .editDb,
        ],
        title: Text(l10n.aboutPageDatabaseVersionItemName),
        description: Text(dbVersion.toString()),
        value: null,
        action: (_) {
          return CIconButton(
            tooltip: l10n.editDb,
            onPressed: () => context.pushNamed(AppRoutes.dbEditor.name),
            icon: const Icon(
              Icons.search_outlined,
              color: Colors.blueGrey,
            ),
          );
        },
      ),
      SettingCard(
        icon: const SettingsIconTile(icon: Icons.event_note_outlined),
        searchKeys: const [.aboutPageLicensesItemName],
        searchAliases: const ['Licenses', 'License'],
        title: Text(l10n.aboutPageLicensesItemName),
        value: null,
        action: (_) => _buildSecondaryPageAction(() => _openLicensesPage(context, ref)),
        onTap: () => _openLicensesPage(context, ref),
      ),
      SettingCard(
        icon: const SettingsIconTile(icon: Icons.help_outline_outlined),
        searchKeys: const [
          .aboutPageHelpItemName,
          .aboutPageInstructionsItemName,
          .faq,
          .aboutPageLogsItemName,
        ],
        searchAliases: const [appName],
        title: Text(l10n.aboutPageHelpItemName),
        value: null,
        action: (_) => _buildSecondaryPageAction(() => _openHelpPage(context, ref)),
        onTap: () => _openHelpPage(context, ref),
      ),
    ];
  }

  /// 二级页入口行尾箭头按钮：与整行点击复用同一跳转回调。
  Widget _buildSecondaryPageAction(VoidCallback onPressed) {
    return CIconButton(
      icon: const Icon(
        Icons.chevron_right_rounded,
        color: Colors.blueGrey,
      ),
      onPressed: onPressed,
    );
  }

  /// 底部社交链接：GitHub、QQ 群与官网图标居中排列。
  Widget _buildSocialLinks(BuildContext context) {
    final sp = context.cSpacings;
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        CIconButton(
          tooltip: 'GitHub',
          icon: const Icon(SimpleIcons.github),
          onPressed: () => githubRepo.askOpenUrl(context),
        ),
        SizedBox(width: sp.sp4),
        CIconButton(
          tooltip: l10n.aboutPageJoinQQGroupItemName,
          icon: const Icon(SimpleIcons.qq),
          onPressed: () => qqGroup.askOpenUrl(context),
        ),
        SizedBox(width: sp.sp4),
        CIconButton(
          tooltip: l10n.aboutPageWebsiteItemName,
          icon: const Icon(MdiIcons.web),
          onPressed: () => clipshareSite.askOpenUrl(context),
        ),
      ],
    );
  }

  /// 打开开源许可页。
  void _openLicensesPage(BuildContext context, WidgetRef ref) {
    _openSecondaryPage(
      context,
      ref,
      route: AppRoutes.licenses,
      embeddedPage: const LicensesPage(embedded: true),
      standalonePage: const LicensesPage(),
    );
  }

  /// 打开帮助页。
  void _openHelpPage(BuildContext context, WidgetRef ref) {
    _openSecondaryPage(
      context,
      ref,
      route: AppRoutes.help,
      embeddedPage: const SettingsHelpPage(embedded: true),
      standalonePage: const SettingsHelpPage(),
    );
  }

  /// 打开关于页二级页：小屏走独立路由，宽屏在设置弹窗右侧内容栈打开。
  void _openSecondaryPage(
    BuildContext context,
    WidgetRef ref, {
    required AppRoutes route,
    required Widget embeddedPage,
    required Widget standalonePage,
  }) {
    if (context.isCompactScreen) {
      context.pushNamed(route.name);
      return;
    }
    final subPageScope = SubPageScope.maybeOf(context);
    if (subPageScope != null) {
      subPageScope.controller.open(embeddedPage);
      return;
    }
    final drawer = ref.read(drawerProvider);
    drawer.controller.push(standalonePage, null);
  }
}

/// 社交图标行的搜索索引项：命中后仅跳转关于分区，不对应可见设置行。
class _AboutSocialLinkEntry implements SettingEntry {
  const _AboutSocialLinkEntry({
    this.searchKeys = const [],
    this.searchAliases = const [],
  });

  @override
  final List<SettingsSearchKey> searchKeys;

  @override
  final List<String> searchAliases;

  @override
  bool get visible => true;

  @override
  String get searchId => '';

  @override
  Widget buildEntry() => const SizedBox.shrink();
}
