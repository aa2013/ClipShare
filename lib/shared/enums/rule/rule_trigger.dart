import 'package:clipshare/l10n/l10n.dart';
import 'package:clipshare/shared/enums/history_content_type.dart';

enum RuleTrigger {
  onCopy,
  onNotification,
  onSms;

  bool match(HistoryContentType type) {
    switch (this) {
      case RuleTrigger.onCopy:
        return type == HistoryContentType.text || type == HistoryContentType.image;
      case RuleTrigger.onNotification:
        return type == HistoryContentType.notification;
      case RuleTrigger.onSms:
        return type == HistoryContentType.sms;
    }
  }

  String get label {
    switch (this) {
      case RuleTrigger.onCopy:
        return l10n.ruleTriggerOnCopyText;
      case RuleTrigger.onNotification:
        return l10n.ruleTriggerOnNotificationText;
      case RuleTrigger.onSms:
        return l10n.ruleTriggerOnSmsText;
    }
  }
}
