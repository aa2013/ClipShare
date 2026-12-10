import 'package:clipshare/shared/utils/cron_util.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('CronUtil.getNextTimes', () {
    test('从起点之后返回指定次数的执行时间', () {
      final times = CronUtil.getNextTimes(
        '*/10 * * * *',
        from: DateTime(2026, 12, 12, 10, 5),
      );

      expect(times, [
        DateTime(2026, 12, 12, 10, 10),
        DateTime(2026, 12, 12, 10, 20),
        DateTime(2026, 12, 12, 10, 30),
        DateTime(2026, 12, 12, 10, 40),
        DateTime(2026, 12, 12, 10, 50),
      ]);
    });

    test('按星期与时刻跨周返回执行时间', () {
      // 2026-12-12 是周六，下一次周一 03:00 为 12-14。
      final times = CronUtil.getNextTimes(
        '0 3 * * 1',
        from: DateTime(2026, 12, 12, 10),
      );

      expect(times, [
        DateTime(2026, 12, 14, 3),
        DateTime(2026, 12, 21, 3),
        DateTime(2026, 12, 28, 3),
        DateTime(2027, 1, 4, 3),
        DateTime(2027, 1, 11, 3),
      ]);
    });

    test('起点所在分钟不计入结果', () {
      final times = CronUtil.getNextTimes(
        '0 3 * * *',
        count: 1,
        from: DateTime(2026, 12, 12, 3),
      );

      expect(times, [DateTime(2026, 12, 13, 3)]);
    });

    test('永不触发的表达式返回空列表', () {
      final times = CronUtil.getNextTimes(
        '0 0 30 2 *',
        from: DateTime(2026),
      );

      expect(times, isEmpty);
    });

    test('段数、取值或语法非法时返回空列表', () {
      final from = DateTime(2026);

      expect(CronUtil.getNextTimes('', from: from), isEmpty);
      expect(CronUtil.getNextTimes('0 0 * *', from: from), isEmpty);
      expect(CronUtil.getNextTimes('not a cron', from: from), isEmpty);
      expect(CronUtil.getNextTimes('60 * * * *', from: from), isEmpty);
      expect(CronUtil.getNextTimes('* * * 13 *', from: from), isEmpty);
    });
  });

  group('CronUtil.getNextTime', () {
    test('返回最近的一次执行时间', () {
      final next = CronUtil.getNextTime('0 12 * * *');

      expect(next, isNotNull);
      expect(next!.hour, 12);
      expect(next.minute, 0);
    });

    test('表达式非法时返回 null', () {
      expect(CronUtil.getNextTime('not a cron'), isNull);
    });
  });
}
