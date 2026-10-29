import 'package:clipshare/l10n/l10n.dart';
import 'package:clipshare_clipboard_listener/enums.dart';

extension PasteWindowResultExtension on PasteResult {
  String get label {
    switch (this) {
      case PasteResult.success:
        return l10n.success;
      case PasteResult.noTargetWindow:
        return l10n.noTargetWindow;
      case PasteResult.openTargetProcessFailed:
        return l10n.openTargetProcessFailed;
      case PasteResult.inspectTargetFailed:
        return l10n.inspectTargetFailed;
      case PasteResult.inspectSelfFailed:
        return l10n.inspectSelfFailed;
      case PasteResult.targetIntegrityHigher:
        return l10n.targetIntegrityHigher;
      case PasteResult.unknown:
        return l10n.unknown;
    }
  }
}
