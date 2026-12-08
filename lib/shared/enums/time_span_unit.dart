import 'package:clipshare/l10n/l10n.dart';

enum TimeSpanUnit {
  day,
  hour,
  minute,
  second;

  int get magnification {
    switch (this) {
      case .day:
        return 24 * 60 * 60;
      case .hour:
        return 60 * 60;
      case .minute:
        return 60;
      case .second:
        return 1;
    }
  }

  String get label {
    switch (this) {
      case .day:
        return l10n.day;
      case .hour:
        return l10n.hour;
      case .minute:
        return l10n.minute;
      case .second:
        return l10n.second;
    }
  }

  static TimeSpanUnit parse(num value) {
    if (value < TimeSpanUnit.minute.magnification) {
      return .second;
    }
    if (value < TimeSpanUnit.hour.magnification) {
      return .minute;
    }
    if (value < TimeSpanUnit.day.magnification) {
      return .hour;
    }
    return .day;
  }
}
