import 'package:clipshare/l10n/l10n.dart';
import 'package:clipshare_ui/clipshare_ui.dart';
import 'package:material_ui/material_ui.dart';

class SettingsSearchField extends StatelessWidget {
  final TextEditingController controller;

  const SettingsSearchField({
    super.key,
    required this.controller,
  });

  @override
  Widget build(BuildContext context) {
    return CInput(
      controller: controller,
      placeholder: l10n.settingsSearchHint,
      prefixIcon: const Icon(Icons.search_rounded),
      clearable: true,
      clearTooltip: l10n.clear,
    );
  }
}
