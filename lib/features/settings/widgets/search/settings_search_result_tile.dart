import 'package:clipshare/features/settings/enums/settings_section.dart';
import 'package:clipshare/features/settings/utils/settings_text_styles.dart';
import 'package:clipshare/features/settings/widgets/section/settings_section_icon.dart';
import 'package:clipshare/shared/extensions/context_extension.dart';
import 'package:clipshare_ui/clipshare_ui.dart';
import 'package:material_ui/material_ui.dart';

class SettingsSearchResultTile extends StatelessWidget {
  final SettingsSearchItem item;
  final VoidCallback onTap;

  const SettingsSearchResultTile({
    super.key,
    required this.item,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return CCard(
      tone: .glass,
      padding: CCardPadding.none,
      child: CListRow(
        icon: SettingsSectionIcon(section: item.section, size: 32),
        action: const Icon(Icons.chevron_right_rounded),
        hoverable: true,
        ripple: true,
        onTap: onTap,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            DefaultTextStyle(
              style: context.textTheme.bodyMedium!.copyWith(
                    color: context.appColors.ink,
                  ),
              child: Text(
                item.title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const SizedBox(height: 2),
            DefaultTextStyle(
              style: SettingsTextStyles.settingDescription(context),
              child: Text(
                item.subtitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
