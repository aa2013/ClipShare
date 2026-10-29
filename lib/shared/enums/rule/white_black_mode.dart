import 'package:clipshare/l10n/l10n.dart';

enum WhiteBlackMode {
  white,
  black,
  defaultMode;

  String get label {
    switch (this) {
      case WhiteBlackMode.white:
        return l10n.ruleDetailModeWhitelist;
      case WhiteBlackMode.black:
        return l10n.ruleDetailModeBlacklist;
      case WhiteBlackMode.defaultMode:
        return l10n.ruleDetailModeDefault;
    }
  }
}
