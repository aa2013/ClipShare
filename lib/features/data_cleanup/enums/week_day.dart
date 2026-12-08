import 'package:clipshare/l10n/l10n.dart';
import 'package:clipshare/shared/utils/log.dart';

/// 一周星期枚举，[value] 为 UnixCron 星期位取值（周日 0，周一 1 …… 周六 6）。
enum WeekDay {
  monday,
  tuesday,
  wednesday,
  thursday,
  friday,
  saturday,
  sunday;

  /// UnixCron 星期位取值
  int get value {
    switch (this) {
      case .monday:
        return 1;
      case .tuesday:
        return 2;
      case .wednesday:
        return 3;
      case .thursday:
        return 4;
      case .friday:
        return 5;
      case .saturday:
        return 6;
      case .sunday:
        return 0;
    }
  }

  /// 本地化星期名称
  String get label {
    switch (this) {
      case .monday:
        return l10n.monday;
      case .tuesday:
        return l10n.tuesday;
      case .wednesday:
        return l10n.wednesday;
      case .thursday:
        return l10n.thursday;
      case .friday:
        return l10n.friday;
      case .saturday:
        return l10n.saturday;
      case .sunday:
        return l10n.sunday;
    }
  }

  /// 按 UnixCron 星期位取值解析，未知值抛出异常
  static WeekDay parse(int value) {
    return WeekDay.values.firstWhere(
      (e) => e.value == value,
      orElse: () {
        logger.debug('WeekDay', "key '$value' unknown");
        throw Exception('Unknown WeekDay value: $value');
      },
    );
  }
}
