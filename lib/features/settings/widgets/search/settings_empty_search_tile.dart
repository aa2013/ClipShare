import 'package:clipshare/l10n/l10n.dart';
import 'package:clipshare/shared/extensions/context_extension.dart';
import 'package:clipshare_ui/clipshare_ui.dart';
import 'package:flutter/widgets.dart';

class SettingsEmptySearchTile extends StatelessWidget {
  const SettingsEmptySearchTile({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = context.currentTheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
      decoration: BoxDecoration(
        color: theme.cardTheme.color ?? theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(10),
      ),
      child: CEmpty(text: l10n.settingsSearchNoMatch, padding: EdgeInsets.zero),
    );
  }
}
