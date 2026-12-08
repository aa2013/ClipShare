import 'package:clipshare/l10n/l10n.dart';

enum WhiteBlackMode {
  white,
  black,
  defaultMode;

  String get label {
    switch (this) {
      case .white:
        return l10n.ruleDetailModeWhitelist;
      case .black:
        return l10n.ruleDetailModeBlacklist;
      case .defaultMode:
        return l10n.ruleDetailModeDefault;
    }
  }
}
