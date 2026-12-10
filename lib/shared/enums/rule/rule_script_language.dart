import 'package:clipshare/shared/utils/log.dart';
import 'package:material_ui/material_ui.dart';
import 'package:simple_icons/simple_icons.dart';

enum RuleScriptLanguage {
  lua,
  unknown;

  static RuleScriptLanguage getValue(String name) =>
      RuleScriptLanguage.values.firstWhere(
        (e) => e.name == name,
        orElse: () {
          logger.debug('RuleScriptLanguage', "key '$name' unknown");
          return .unknown;
        },
      );

  IconData get icon {
    switch (this) {
      case .lua:
        return SimpleIcons.lua;
      case .unknown:
        return Icons.question_mark_outlined;
    }
  }
}
