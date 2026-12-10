import 'package:clipshare/core/settings/quick/quick_settings_provider.dart';
import 'package:clipshare/features/settings/enums/settings_section.dart';
import 'package:clipshare/features/settings/utils/settings_text_styles.dart';
import 'package:clipshare/features/settings/widgets/section/settings_section_icon.dart';
import 'package:clipshare/l10n/l10n.dart';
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
    final quickSettings = ref.watch(quickSettingsProvider).requireValue;
    final subtitle = _sectionSubtitle(quickSettings.language);
    // 一级卡片与设置分组统一使用玻璃底色。
    return CCard(
      tone: .glass,
      customPadding: const EdgeInsets.all(14),
      borderRadius: context.cRadii.borderLg,
      onTap: onTap,
      child: Row(
        children: [
          SettingsSectionIcon(section: section),
          const SizedBox(width: 12),
          Expanded(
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
                  const SizedBox(height: 2),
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
          const SizedBox(width: 10),
          const Icon(Icons.chevron_right_rounded, color: Colors.blueGrey),
        ],
      ),
    );
  }

  /// 生成设置分区副标题，语言分区需要展示当前生效的语言名称。
  String _sectionSubtitle(AppLanguage currentLanguage) {
    if (section == .log) {
      return '';
    }
    if (section == .language) {
      for (final lg in languageSelections) {
        if (lg.value == currentLanguage) {
          return lg.label;
        }
      }
      return l10n.unknown;
    }
    return section.subtitle;
  }
}
