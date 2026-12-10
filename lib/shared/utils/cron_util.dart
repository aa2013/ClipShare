import 'package:easy_cron/easy_cron.dart' as easy_cron;

/// Unix 五段式 cron 的执行时间计算。
///
/// 仅用 easy_cron 解析表达式，不用它的 next 方法：其内部无搜索上限，
/// 语法合法但永不触发的表达式（如 2 月 30 日）会陷入死循环。
class CronUtil {
  /// 向后查找的天数上限：覆盖闰年与世纪非闰年，用于识别永不触发的表达式。
  static const int _maxSearchDays = 366 * 8;

  /// 计算表达式在 [from] 之后最近的 [count] 次执行时间。
  ///
  /// [from] 缺省取当前时间，起点所在分钟不计入结果；
  /// 表达式非法或 [#_maxSearchDays] 内不触发时返回空列表。
  static List<DateTime> getNextTimes(
    String cron, {
    int count = 5,
    DateTime? from,
  }) {
    if (count <= 0) {
      return const [];
    }
    final fields = _parse(cron);
    if (fields == null) {
      return const [];
    }
    final base = from ?? DateTime.now();
    final start = DateTime(base.year, base.month, base.day, base.hour, base.minute);
    final times = <DateTime>[];
    for (var offset = 0; offset < _maxSearchDays && times.length < count; offset++) {
      final day = DateTime(start.year, start.month, start.day + offset);
      if (!fields.months.contains(day.month)) {
        continue;
      }
      if (!fields.daysOfMonth.contains(day.day)) {
        continue;
      }
      if (!fields.daysOfWeek.contains(day.weekday)) {
        continue;
      }
      for (final hour in fields.hours) {
        for (final minute in fields.minutes) {
          final time = DateTime(day.year, day.month, day.day, hour, minute);
          if (!time.isAfter(start)) {
            continue;
          }
          times.add(time);
          if (times.length == count) {
            break;
          }
        }
        if (times.length == count) {
          break;
        }
      }
    }
    return times;
  }

  /// 计算下次执行时间；表达式非法或永不触发时返回 null。
  static DateTime? getNextTime(String cron) {
    final times = getNextTimes(cron, count: 1);
    return times.isEmpty ? null : times.first;
  }

  /// 解析表达式并展开通配字段；段数或取值非法时返回 null。
  static _CronFields? _parse(String cron) {
    final expression = cron.trim();
    if (expression.isEmpty) {
      return null;
    }
    // easy_cron 用断言校验段数与取值范围，release 下断言会被剥离，这里自行复核。
    final isPreset = expression.startsWith('@');
    if (!isPreset && expression.split(RegExp(r'\s+')).length != 5) {
      return null;
    }
    final easy_cron.CronSchedule schedule;
    try {
      schedule = easy_cron.UnixCronParser().parse(expression);
    } catch (_) {
      return null;
    }
    final minutes = _expand(schedule.minutes, 0, Duration.minutesPerHour - 1);
    final hours = _expand(schedule.hours, 0, Duration.hoursPerDay - 1);
    final daysOfMonth = _expand(schedule.daysOfMonth, 1, 31);
    final months = _expand(schedule.months, 1, DateTime.december);
    final daysOfWeek = _expand(schedule.daysOfWeek, DateTime.monday, DateTime.sunday);
    if (minutes == null ||
        hours == null ||
        daysOfMonth == null ||
        months == null ||
        daysOfWeek == null) {
      return null;
    }
    return _CronFields(
      minutes: minutes,
      hours: hours,
      daysOfMonth: daysOfMonth,
      months: months,
      daysOfWeek: daysOfWeek,
    );
  }

  /// 展开字段取值：empty 集合表示通配，展开为 [min]..[max]。
  ///
  /// 任一取值越界时返回 null；结果升序，供逐日逐时命中。
  static List<int>? _expand(Set<int>? values, int min, int max) {
    final fields = values == null || values.isEmpty
        ? [for (var value = min; value <= max; value++) value]
        : (values.toList()..sort());
    for (final value in fields) {
      if (value < min || value > max) {
        return null;
      }
    }
    return fields;
  }
}

/// 解析后的 cron 字段，均已展开为升序候选值。
class _CronFields {
  const _CronFields({
    required this.minutes,
    required this.hours,
    required this.daysOfMonth,
    required this.months,
    required this.daysOfWeek,
  });

  final List<int> minutes;
  final List<int> hours;
  final List<int> daysOfMonth;
  final List<int> months;
  final List<int> daysOfWeek;
}
