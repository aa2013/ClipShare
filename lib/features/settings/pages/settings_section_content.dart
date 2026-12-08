import 'package:clipshare/features/settings/utils/settings_text_styles.dart';
import 'package:clipshare/features/settings/widgets/card/setting_search_highlight_scope.dart';
import 'package:clipshare/l10n/l10n_provider.dart';
import 'package:clipshare/shared/extensions/context_extension.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../enums/settings_section.dart';
import '../utils/settings_section_view_factory.dart';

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
    if (targetSection == .statistics) {
      return content;
    }
    if (embedded) {
      return _buildEmbeddedSection(context, targetSection, content);
    }
    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        title: _SettingsSectionAppBarTitle(section: targetSection),
      ),
      body: content,
    );
  }

  Widget _buildEmbeddedSection(
    BuildContext context,
    SettingsSection targetSection,
    Widget content,
  ) {
    final theme = context.currentTheme;
    final iconBg = _sectionIconBackground(context);
    return Material(
      color: Colors.transparent,
      child: SafeArea(
        child: Container(
          color: Colors.transparent,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(22, 18, 22, 12),
                child: Row(
                  children: [
                    Container(
                      width: 42,
                      height: 42,
                      decoration: BoxDecoration(
                        color: iconBg,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Icon(targetSection.icon, size: 22),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            targetSection.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700),
                          ),
                          if (targetSection.subtitle.isNotEmpty) ...[
                            const SizedBox(height: 3),
                            Text(
                              targetSection.subtitle,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: SettingsTextStyles.sectionSubtitle(context),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(child: content),
            ],
          ),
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

Color _sectionIconBackground(BuildContext context) {
  final theme = context.currentTheme;
  if (!context.isDarkMode) {
    return Color.alphaBlend(
      Colors.blueGrey.withValues(alpha: 0.12),
      theme.colorScheme.surface,
    );
  }
  return Color.alphaBlend(
    Colors.blueGrey.withValues(alpha: 0.20),
    theme.appBarTheme.backgroundColor ?? theme.colorScheme.surface,
  );
}
