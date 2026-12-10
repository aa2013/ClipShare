import 'package:clipshare/core/settings/data_cleanup/data_cleanup_freq.dart';
import 'package:clipshare/features/data_cleanup/enums/week_day.dart';
import 'package:clipshare/shared/utils/cron_util.dart';

/// 构建自动清理的 UnixCron 表达式。
///
/// [frequency] 为 day/week 时由分/时（/星期）字段生成；
/// 为 cron 时返回用户输入 [cronInput]（去除首尾空白）。
/// [minute]/[hour] 为两位字符串，如 "30"、"08"。
String buildCronExpression({
  required DataCleanupFreq frequency,
  required String minute,
  required String hour,
  WeekDay? weekDay,
  required String cronInput,
}) {
  if (frequency == .day) {
    return '$minute $hour * * *';
  }
  if (frequency == .week) {
    return '$minute $hour * * ${weekDay?.value ?? 1}';
  }
  return cronInput.trim();
}

/// 计算表达式的下次执行时间，表达式非法时返回 null。
DateTime? nextExecTimeOf(String cron) {
  return CronUtil.getNextTime(cron);
}

/// 计算表达式未来 [count] 次执行时间，表达式非法或永不触发时返回空列表。
List<DateTime> nextExecTimesOf(String cron, {int count = 5}) {
  return CronUtil.getNextTimes(cron, count: count);
}

/// 解析 [buildCronExpression] 为每天/每周生成的表达式，取回分、时与星期。
///
/// 仅识别 `分 时 * * *` 与 `分 时 * * 周` 两种形状，分、时补零成两位字符串；
/// 其余表达式返回 null。星期位非法时 [weekDay] 为 null，不影响分、时。
({String minute, String hour, WeekDay? weekDay})? parseScheduleCron(String cron) {
  final fields = cron.trim().split(RegExp(r'\s+'));
  if (fields.length != 5 || fields[2] != '*' || fields[3] != '*') {
    return null;
  }
  final minute = _twoDigitField(fields[0], Duration.minutesPerHour);
  final hour = _twoDigitField(fields[1], Duration.hoursPerDay);
  if (minute == null || hour == null) {
    return null;
  }
  final weekDay = fields[4] == '*' ? null : _weekDayOf(fields[4]);
  return (minute: minute, hour: hour, weekDay: weekDay);
}

/// 纯数字字段补零成两位；非纯数字或超出 [0, upperBound) 时返回 null。
String? _twoDigitField(String field, int upperBound) {
  final value = int.tryParse(field);
  if (value == null || value < 0 || value >= upperBound) {
    return null;
  }
  return value.toString().padLeft(2, '0');
}

/// UnixCron 星期位取值转枚举；非数字或非法取值返回 null。
WeekDay? _weekDayOf(String field) {
  final value = int.tryParse(field);
  if (value == null) {
    return null;
  }
  try {
    return WeekDay.parse(value);
  } catch (_) {
    return null;
  }
}
