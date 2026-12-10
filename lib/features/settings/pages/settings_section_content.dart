import 'package:clipshare/features/settings/enums/settings_section.dart';
import 'package:clipshare/features/settings/utils/settings_layout.dart';
import 'package:clipshare/features/settings/utils/settings_section_view_factory.dart';
import 'package:clipshare/features/settings/widgets/card/setting_group_label.dart';
import 'package:clipshare/features/settings/widgets/card/setting_search_highlight_scope.dart';
import 'package:clipshare/l10n/l10n_provider.dart';
import 'package:clipshare/shared/extensions/context_extension.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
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
    // 统计页自带页面骨架（小屏 AppBar / 宽屏卡片），不再叠加一级 Scaffold。
    if (targetSection == .statistics) {
      return content;
    }
    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        title: _SettingsSectionAppBarTitle(section: targetSection),
      ),
      body: content,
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

class _SettingsSectionAppBarTitle extends StatelessWidget {
  final SettingsSection section;

  const _SettingsSectionAppBarTitle({
    required this.section,
  });

  @override
  Widget build(BuildContext context) {
    final theme = context.currentTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Text(
          section.title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
        ),
      ],
    );
  }
}
