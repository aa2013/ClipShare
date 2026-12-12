import 'package:clipshare/core/database/app_database.dart';
import 'package:clipshare/core/database/app_database_provider.dart';
import 'package:clipshare/core/services/device/device_provider.dart';
import 'package:clipshare/core/services/device/local_device_info_provider.dart';
import 'package:clipshare/core/settings/data_cleanup/data_cleanup_config.dart';
import 'package:clipshare/core/settings/data_cleanup/data_cleanup_config_provider.dart';
import 'package:clipshare/core/settings/data_cleanup/data_cleanup_freq.dart';
import 'package:clipshare/features/data_cleanup/enums/week_day.dart';
import 'package:clipshare/features/data_cleanup/providers/data_cleanup_page_provider.dart';
import 'package:clipshare/shared/enums/history_content_type.dart';
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/history_notifier_fakes.dart';

/// 数据清理配置固定为给定值，不读数据库。
class _FakeConfigNotifier extends DataCleanupConfigNotifier {
  _FakeConfigNotifier(this.config);

  final DataCleanupConfig? config;

  @override
  Future<DataCleanupConfig?> build() async => config;
}

/// 生成带计划与过滤条件的已保存配置。
DataCleanupConfig _config({
  DataCleanupFreq frequency = DataCleanupFreq.week,
  String? cron = '30 03 * * 5',
}) {
  return DataCleanupConfig(
    tags: ['work'],
    devIds: ['dev-1'],
    contentTypes: [HistoryContentType.image],
    saveTopData: false,
    removeFiles: true,
    autoClean: true,
    autoCleanFreq: frequency,
    cron: cron,
    saveDays: 7,
  );
}

void main() {
  late AppDatabase database;
  late ProviderContainer container;

  /// 以给定已保存配置挂载页面 notifier。
  ///
  /// 页面在 build 内同步读取配置、设备与本机信息，须先等这些 provider 就绪；
  /// 标签与设备列表由 build 内发起的异步加载填充。
  Future<DataCleanupPageNotifier> pumpNotifier(DataCleanupConfig? config) async {
    container = ProviderContainer(
      overrides: [
        appDbProvider.overrideWith((ref) async => database),
        deviceProvider.overrideWith(FakeDeviceNotifier.new),
        localDeviceInfoProvider.overrideWith((ref) async => fakeLocalDeviceInfo()),
        dataCleanupConfigProvider.overrideWith(() => _FakeConfigNotifier(config)),
      ],
    );
    addTearDown(container.dispose);
    await Future.wait([
      container.read(appDbProvider.future),
      container.read(deviceProvider.future),
      container.read(localDeviceInfoProvider.future),
      container.read(dataCleanupConfigProvider.future),
    ]);
    final notifier = container.read(dataCleanupPageProvider.notifier);
    // 页面 provider 不常驻，由界面监听保活；这里用空监听替代，避免异步加载完成前被回收。
    final subscription = container.listen(dataCleanupPageProvider, (_, __) {});
    addTearDown(subscription.close);
    await pumpEventQueue();
    return notifier;
  }

  DataCleanupPageState state() => container.read(dataCleanupPageProvider);

  setUp(() {
    database = AppDatabase(NativeDatabase.memory());
  });

  tearDown(() async {
    await database.close();
  });

  test('每周计划从已保存的 cron 回填执行时分与星期', () async {
    await pumpNotifier(_config());

    expect(state().selectedHour, '03');
    expect(state().selectedMinute, '30');
    expect(state().selectedWeekDay, WeekDay.friday);
    final nextExecTime = state().nextExecTime;
    expect(nextExecTime, isNotNull);
    expect(nextExecTime!.weekday, DateTime.friday);
    expect(nextExecTime.hour, 3);
    expect(nextExecTime.minute, 30);
  });

  test('已保存 cron 形状不符时沿用默认时刻', () async {
    await pumpNotifier(
      _config(frequency: DataCleanupFreq.day, cron: '*/10 * * * *'),
    );

    expect(state().selectedHour, '00');
    expect(state().selectedMinute, '00');
    expect(state().selectedWeekDay, isNull);
    expect(state().cronInput, '*/10 * * * *');
    expect(state().nextExecTime, isNotNull);
  });

  test('过滤条件与保留选项从已保存配置回填', () async {
    await pumpNotifier(_config());

    expect(state().selectedTags, {'work'});
    expect(state().selectedDevs, {'dev-1'});
    expect(state().selectedContentTypes, {HistoryContentType.image});
    expect(state().saveTopData, isFalse);
    expect(state().removeFiles, isTrue);
    expect(state().useDaysFilter, isTrue);
    expect(state().saveDays, 7);
    expect(state().autoClean, isTrue);
    expect(state().frequency, DataCleanupFreq.week);
  });

  test('无已保存配置时使用默认状态', () async {
    await pumpNotifier(null);

    expect(state().selectedHour, '00');
    expect(state().selectedMinute, '00');
    expect(state().saveTopData, isTrue);
    expect(state().useDaysFilter, isFalse);
    expect(state().autoClean, isFalse);
    expect(state().nextExecTime, isNotNull);
  });

  test('异步加载全部标签与含本机的设备列表', () async {
    await database.historyTagDao.add(const HistoryTag(id: 1, tagName: 'b', hisId: 1));
    await database.historyTagDao.add(const HistoryTag(id: 2, tagName: 'a', hisId: 1));

    await pumpNotifier(null);

    expect(state().allTags, {'a', 'b'});
    expect(state().allDevices.map((dev) => dev.guid), ['guid']);
  });

  test('可空字段传 null 即置空，不传保持原值', () {
    final nextExecTime = DateTime(2026);
    final base = const DataCleanupPageState().copyWith(
      startDate: '2026-01-01',
      endDate: '2026-01-02',
      selectedWeekDay: WeekDay.monday,
      nextExecTime: nextExecTime,
    );

    final cleared = base.copyWith(startDate: null, endDate: null, nextExecTime: null);
    expect(cleared.startDate, isNull);
    expect(cleared.endDate, isNull);
    expect(cleared.nextExecTime, isNull);
    expect(cleared.selectedWeekDay, WeekDay.monday);

    final kept = base.copyWith(saveDays: 3);
    expect(kept.startDate, '2026-01-01');
    expect(kept.endDate, '2026-01-02');
    expect(kept.nextExecTime, nextExecTime);
  });

  test('cron 由合法改为非法后下次执行时间置空', () async {
    final notifier = await pumpNotifier(null);
    expect(state().nextExecTime, isNotNull);

    notifier
      ..setFrequency(.cron)
      ..updateCronInput('0 3 * * *');
    expect(state().nextExecTime, isNotNull);

    notifier.updateCronInput('not a cron');
    expect(state().nextExecTime, isNull);
  });

  test('日期范围可设置也可整体清除', () async {
    final notifier = await pumpNotifier(null);

    notifier.setDateRange(start: DateTime(2026, 1, 1), end: DateTime(2026, 1, 2));
    expect(state().startDate, '2026-01-01');
    expect(state().endDate, '2026-01-02');

    notifier.setDateRange();
    expect(state().startDate, isNull);
    expect(state().endDate, isNull);
  });

  test('设置执行时刻后保存两位时分并重算下次执行时间', () async {
    final notifier = await pumpNotifier(null);

    notifier.setTime(hour: 7, minute: 5);

    expect(state().selectedHour, '07');
    expect(state().selectedMinute, '05');
    expect(state().nextExecTime!.hour, 7);
    expect(state().nextExecTime!.minute, 5);
  });
}
