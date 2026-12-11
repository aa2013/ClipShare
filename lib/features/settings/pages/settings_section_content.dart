import 'package:clipshare/features/settings/enums/settings_section.dart';
import 'package:clipshare/features/settings/utils/settings_layout.dart';
import 'package:clipshare/features/settings/utils/settings_section_view_factory.dart';
import 'package:clipshare/features/settings/widgets/card/setting_group_label.dart';
import 'package:clipshare/features/settings/widgets/card/setting_search_highlight_scope.dart';
import 'package:clipshare/l10n/l10n.dart';
import 'package:clipshare/l10n/l10n_provider.dart';
import 'package:clipshare_ui/clipshare_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

/// 设置分区内容页路由参数，go_router 通过 extra 携带目标分区与需要高亮的搜索项 id。
class SettingsSectionRouteArgs {
  final SettingsSection section;
  final String? highlightedSearchId;

  const SettingsSectionRouteArgs({
    required this.section,
    this.highlightedSearchId,
  });
}

class SettingsSectionContentPage extends ConsumerWidget {
  final SettingsSection? section;
  final bool embedded;
  final String? highlightedSearchId;

  const SettingsSectionContentPage({
    super.key,
    this.section,
    this.embedded = false,
    this.highlightedSearchId,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(appLocalizationsProvider);
    final targetSection = section ?? .preference;
    final content = SettingSearchHighlightScope(
      searchId: highlightedSearchId,
      child: buildSettingsSectionContent(targetSection, embedded: embedded),
    );
    if (embedded) {
      return _buildEmbeddedSection(targetSection, content);
    }
    // 小屏二级页顶栏与首页节栏同款，返回操作显式退出当前路由。
    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: CAppBar(
        leading: CIconButton(
          size: .sm,
          tooltip: l10n.back,
          onPressed: () => context.pop(),
          icon: const Icon(Icons.chevron_left),
        ),
        icon: Icon(targetSection.icon),
        title: targetSection.title,
      ),
      body: SafeArea(top: false, child: content),
    );
  }

  /// 宽屏嵌入形态：分组标题 + 分区内容，与原型右侧内容一致。
  Widget _buildEmbeddedSection(
    SettingsSection targetSection,
    Widget content,
  ) {
    return Material(
      color: Colors.transparent,
      child: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: SettingsLayout.groupLabelPadding,
              child: SettingGroupLabel(text: targetSection.title),
            ),
            Expanded(child: content),
          ],
        ),
      ),
    );
  }
}
