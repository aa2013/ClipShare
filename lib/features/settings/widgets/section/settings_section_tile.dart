import 'package:clipshare/features/settings/enums/settings_section.dart';
import 'package:clipshare/features/settings/utils/settings_text_styles.dart';
import 'package:clipshare/features/settings/widgets/section/settings_section_icon.dart';
import 'package:clipshare/shared/extensions/context_extension.dart';
import 'package:clipshare_ui/clipshare_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

class SettingsSectionTile extends ConsumerWidget {
  final SettingsSection section;
  final VoidCallback onTap;

  const SettingsSectionTile({
    super.key,
    required this.section,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final subtitle = section.subtitle;
    // 一级卡片与设置分组统一使用玻璃底色。
    return CCard(
      tone: .glass,
      customPadding: const EdgeInsets.all(SettingsTextStyles.sectionTilePadding),
      borderRadius: context.cRadii.borderLg,
      onTap: onTap,
      child: Row(
        children: [
          SettingsSectionIcon(section: section),
          const SizedBox(width: 12),
          Expanded(
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: SettingsTextStyles.sectionTileContentHeight),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    section.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: context.textTheme.bodyMedium?.copyWith(
                      color: context.appColors.ink,
                    ),
                  ),
                  if (subtitle.isNotEmpty) ...[
                    const SizedBox(height: SettingsTextStyles.titleDescriptionGap),
                    Text(
                      subtitle,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: SettingsTextStyles.sectionSubtitle(context),
                    ),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(width: 10),
          const Icon(Icons.chevron_right_rounded, color: Colors.blueGrey),
        ],
      ),
    );
  }
}
