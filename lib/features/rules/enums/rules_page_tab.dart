import 'package:clipshare/l10n/l10n.dart';

/// 规则页的页签标识。
enum RulesPageTab {
  rules,
  modules,
  scripts;

  /// 当前语言下的页签标题。
  String get title => switch (this) {
    .rules => l10n.rules,
    .modules => l10n.modules,
    .scripts => l10n.scripts,
  };
}
