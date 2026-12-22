import 'package:clipshare/l10n/l10n.dart';
import 'package:clipshare_ui/clipshare_ui.dart';
import 'package:material_ui/material_ui.dart';

class SettingsSearchField extends StatelessWidget {
  final TextEditingController controller;

  /// 进入页面时是否自动聚焦输入框。
  final bool autofocus;

  const SettingsSearchField({
    super.key,
    required this.controller,
    this.autofocus = false,
  });

  @override
  Widget build(BuildContext context) {
    return CInput(
      controller: controller,
      autofocus: autofocus,
      placeholder: l10n.settingsSearchHint,
      prefixIcon: const Icon(Icons.search_rounded),
      clearable: true,
      clearTooltip: l10n.clear,
    );
  }
}
