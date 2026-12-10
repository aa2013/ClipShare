import 'package:clipshare/l10n/l10n.dart';
import 'package:clipshare_clipboard_listener/enums.dart';
import 'package:material_ui/material_ui.dart';

extension ClipboardListeningWayExt on ClipboardListeningWay {
  String get label {
    switch (this) {
      case ClipboardListeningWay.logs:
        return l10n.clipboardListeningWithSystemLogs;
      case ClipboardListeningWay.hiddenApi:
        return l10n.clipboardListeningWithSystemHiddenApi;
      default:
        return l10n.unknown;
    }
  }

  /// 监听方式图标
  IconData get icon {
    return switch (this) {
      ClipboardListeningWay.logs => Icons.list_alt,
      ClipboardListeningWay.hiddenApi => Icons.visibility_off,
    };
  }
}
