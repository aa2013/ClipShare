import 'package:clipshare/features/settings/enums/settings_section.dart';
import 'package:clipshare/features/settings/widgets/section/settings_icon_tile.dart';
import 'package:material_ui/material_ui.dart';

class SettingsSectionIcon extends StatelessWidget {
  final SettingsSection section;
  final double size;

  const SettingsSectionIcon({
    super.key,
    required this.section,
    this.size = SettingsIconTile.defaultSize,
  });

  @override
  Widget build(BuildContext context) {
    return SettingsIconTile(icon: section.icon, size: size);
  }
}
