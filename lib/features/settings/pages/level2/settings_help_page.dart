import 'package:clipshare/core/constants/url_constants.dart';
import 'package:clipshare/features/home/providers/drawer_provider.dart';
import 'package:clipshare/features/settings/widgets/card/setting_card.dart';
import 'package:clipshare/features/settings/widgets/card/setting_card_group.dart';
import 'package:clipshare/features/settings/widgets/card/setting_entry.dart';
import 'package:clipshare/features/settings/widgets/section/settings_icon_tile.dart';
import 'package:clipshare/features/update_log/pages/update_log_page.dart';
import 'package:clipshare/l10n/l10n.dart';
import 'package:clipshare/routing/app_routes.dart';
import 'package:clipshare/shared/extensions/context_extension.dart';
import 'package:clipshare/shared/extensions/string_extension.dart';
import 'package:clipshare/shared/widgets/app_bar_back_button.dart';
import 'package:clipshare/shared/widgets/base/sub_page_header.dart';
import 'package:clipshare/shared/widgets/base/sub_page_scope.dart';
import 'package:clipshare_ui/clipshare_ui.dart';
import 'package:flutter_material_design_icons/flutter_material_design_icons.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

/// 关于页的帮助二级页：使用说明、常见问题与更新日志入口。
class SettingsHelpPage extends ConsumerWidget {
  /// 是否作为设置弹窗内二级页展示：由二级页头承担标题与返回。
  final bool embedded;

  const SettingsHelpPage({
    super.key,
    this.embedded = false,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final content = ListView(
      padding: embedded ? const EdgeInsets.fromLTRB(18, 8, 18, 18) : const EdgeInsets.fromLTRB(8, 12, 8, 12),
      children: [
        SettingCardGroup(
          showHeader: false,
          cardList: _buildHelpEntries(context, ref),
        ),
        const SizedBox(height: 10),
      ],
    );
    if (embedded) {
      return Column(
        children: [
          SubPageHeader(title: l10n.aboutPageHelpItemName),
          Expanded(child: content),
        ],
      );
    }
    if (context.isCompactScreen) {
      return Scaffold(
        backgroundColor: Colors.transparent,
        appBar: CAppBar(
          leading: const AppBarBackButton(),
          icon: const Icon(Icons.help_outline_outlined),
          title: l10n.aboutPageHelpItemName,
        ),
        body: SafeArea(top: false, child: content),
      );
    }
    return Card(
      color: context.scaffoldBackgroundColor,
      elevation: 0,
      margin: const EdgeInsets.all(8),
      child: content,
    );
  }

  /// 帮助条目：使用说明、常见问题打开网页，更新日志打开内置更新日志页。
  List<SettingEntry> _buildHelpEntries(BuildContext context, WidgetRef ref) {
    return [
      SettingCard(
        icon: const SettingsIconTile(icon: Icons.help_outline_outlined),
        title: Text(l10n.aboutPageInstructionsItemName),
        value: null,
        action: (_) => _buildRowAction(
          icon: Icons.open_in_new_rounded,
          tooltip: l10n.openLink,
          onPressed: () => usageWeb.askOpenUrl(context),
        ),
        onTap: () => usageWeb.askOpenUrl(context),
      ),
      SettingCard(
        icon: const SettingsIconTile(icon: Icons.quiz_outlined),
        title: Text(l10n.faq),
        value: null,
        action: (_) => _buildRowAction(
          icon: Icons.open_in_new_rounded,
          tooltip: l10n.openLink,
          onPressed: () => faqUrl.askOpenUrl(context),
        ),
        onTap: () => faqUrl.askOpenUrl(context),
      ),
      SettingCard(
        icon: const SettingsIconTile(icon: MdiIcons.update),
        title: Text(l10n.aboutPageLogsItemName),
        value: null,
        action: (_) => _buildRowAction(
          icon: Icons.chevron_right_rounded,
          onPressed: () => _openUpdateLogPage(context, ref),
        ),
        onTap: () => _openUpdateLogPage(context, ref),
      ),
    ];
  }

  /// 行尾图标按钮：与整行点击复用同一跳转回调。
  Widget _buildRowAction({
    required IconData icon,
    required VoidCallback onPressed,
    String? tooltip,
  }) {
    return CIconButton(
      tooltip: tooltip,
      icon: Icon(
        icon,
        color: Colors.blueGrey,
      ),
      onPressed: onPressed,
    );
  }

  /// 打开更新日志：小屏走独立路由，宽屏在设置弹窗右侧二级页栈内打开。
  void _openUpdateLogPage(BuildContext context, WidgetRef ref) {
    if (context.isCompactScreen) {
      context.pushNamed(AppRoutes.updateLog.name);
      return;
    }
    final subPageScope = SubPageScope.maybeOf(context);
    if (subPageScope != null) {
      subPageScope.controller.open(const UpdateLogPage(embedded: true));
      return;
    }
    final drawer = ref.read(drawerProvider);
    drawer.controller.push(const UpdateLogPage(), null);
  }
}
