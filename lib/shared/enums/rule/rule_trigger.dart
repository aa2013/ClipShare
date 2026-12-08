import 'package:clipshare/l10n/l10n.dart';
import 'package:clipshare/shared/enums/history_content_type.dart';

enum RuleTrigger {
  onCopy,
  onNotification,
  onSms;

  bool match(HistoryContentType type) {
    switch (this) {
      case .onCopy:
        return type == .text || type == .image;
      case .onNotification:
        return type == .notification;
      case .onSms:
        return type == .sms;
    }
  }

  String get label {
    switch (this) {
      case .onCopy:
        return l10n.ruleTriggerOnCopyText;
      case .onNotification:
        return l10n.ruleTriggerOnNotificationText;
      case .onSms:
        return l10n.ruleTriggerOnSmsText;
    }
  }
}
