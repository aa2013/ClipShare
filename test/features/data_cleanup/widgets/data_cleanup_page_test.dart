import 'package:clipshare/core/database/app_database.dart';
import 'package:clipshare/core/database/app_database_provider.dart';
import 'package:clipshare/core/database/tables/device.dart';
import 'package:clipshare/core/services/clipboard/clipboard_source_provider.dart';
import 'package:clipshare/core/services/device/device_provider.dart';
import 'package:clipshare/core/services/device/device_registry.dart';
import 'package:clipshare/core/services/device/local_device_info_provider.dart';
import 'package:clipshare/core/settings/data_cleanup/data_cleanup_config.dart';
import 'package:clipshare/core/settings/data_cleanup/data_cleanup_config_provider.dart';
import 'package:clipshare/core/settings/data_cleanup/data_cleanup_freq.dart';
import 'package:clipshare/features/data_cleanup/pages/data_cleanup_page.dart';
import 'package:clipshare/features/data_cleanup/providers/data_cleanup_page_provider.dart';
import 'package:clipshare/features/data_cleanup/widgets/auto_clean_view.dart';
import 'package:clipshare/features/data_cleanup/widgets/data_cleanup_device_chips.dart';
import 'package:clipshare/features/data_cleanup/widgets/data_cleanup_filter_row.dart';
import 'package:clipshare/features/data_cleanup/widgets/manual_clean_view.dart';
import 'package:clipshare/features/settings/pages/settings_section_content.dart';
import 'package:clipshare/features/settings/widgets/card/setting_group_label.dart';
import 'package:clipshare/l10n/gen/app_localizations_en.dart';
import 'package:clipshare/l10n/l10n.dart';
import 'package:clipshare/l10n/l10n_global.dart';
import 'package:clipshare/shared/utils/dialog.dart';
import 'package:clipshare/shared/utils/toast.dart';
import 'package:clipshare_ui/clipshare_ui.dart';
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../helpers/history_notifier_fakes.dart';

/// 数据清理配置固定为给定值，不读数据库。
class _FakeConfigNotifier extends DataCleanupConfigNotifier {
  _FakeConfigNotifier(this.config);

  final DataCleanupConfig? config;

  @override
  Future<DataCleanupConfig?> build() async => config;
}

/// 设备状态固定为给定的已配对设备加本机，避免触库。
class _DevicesNotifier extends DeviceNotifier {
  _DevicesNotifier(this.devices);

  final List<Device> devices;

  @override
  Future<DeviceState> build() async {
    return DeviceState(
      storedDevices: {for (final dev in devices) dev.guid: dev},
      discoveryDevices: const {},
      registry: DeviceRegistry(),
      self: emptyDevice(guid: 'self', devName: 'Self', uid: 0, type: 'Windows', isPaired: true),
      selfId: 'self',
    );
  }
}

/// 未来执行时间清单中单行时间的格式。
final _execTimePattern = RegExp(r'^\d{4}-\d{2}-\d{2} \d{2}:\d{2}$');

/// toast 入场动画结束时长大致所需的时长。
const _toastShown = Duration(milliseconds: 400);

/// 等待 toast 自行消失的时长，长于其 4 秒的展示时间。
const _toastGone = Duration(seconds: 5);

/// 等待 toast 入场；倒计时动画会被 pumpAndSettle 走完，须按固定时长 pump。
Future<void> _showToast(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(_toastShown);
}

/// 生成已开启自动清理的配置。
DataCleanupConfig _autoCleanConfig(DataCleanupFreq frequency, String cron) {
  return DataCleanupConfig(
    tags: const [],
    devIds: const [],
    contentTypes: const [],
    saveTopData: true,
    removeFiles: false,
    autoClean: true,
    autoCleanFreq: frequency,
    cron: cron,
  );
}

void main() {
  late ProviderContainer container;

  setUp(() {
    l10n = AppLocalizationsEn();
  });

  /// 建好页面依赖的容器：配置、设备与本机信息在返回前已就绪，[tags] 已写入内存库。
  ///
  /// 这些 provider 由应用启动链路预载；测试里没有该链路，须在挂载前手动等就绪。
  Future<void> createContainer(
    WidgetTester tester, {
    DataCleanupConfig? config,
    List<String> tags = const [],
    List<Device> devices = const [],
  }) async {
    final database = AppDatabase(NativeDatabase.memory());
    addTearDown(database.close);
    // 内存库读写是真实异步，需在 runAsync 内完成。
    await tester.runAsync(() async {
      for (var i = 0; i < tags.length; i++) {
        await database.historyTagDao.add(HistoryTag(id: i + 1, tagName: tags[i], hisId: 1));
      }
    });
    final created = ProviderContainer(
      overrides: [
        appDbProvider.overrideWith((ref) async => database),
        deviceProvider.overrideWith(() => _DevicesNotifier(devices)),
        localDeviceInfoProvider.overrideWith((ref) async => fakeLocalDeviceInfo()),
        dataCleanupConfigProvider.overrideWith(() => _FakeConfigNotifier(config)),
        clipboardSourceProvider.overrideWith(FakeClipboardSourceNotifier.new),
      ],
    );
    addTearDown(created.dispose);
    await tester.runAsync(
      () => Future.wait([
        created.read(appDbProvider.future),
        created.read(deviceProvider.future),
        created.read(localDeviceInfoProvider.future),
        created.read(dataCleanupConfigProvider.future),
        created.read(clipboardSourceProvider.future),
      ]),
    );
    container = created;
  }

  /// 挂载 [home] 的应用壳，套用应用主题与页面依赖的容器。
  Widget appWith(Widget home) {
    return UncontrolledProviderScope(
      container: container,
      child: MaterialApp(
        theme: CTheme.light(material: const CMaterialConfig(useBlur: false)),
        // 与应用一致：toast 宿主叠在导航器之上。
        builder: (context, child) => Stack(
          children: [
            child!,
            Align(
              alignment: Alignment.topCenter,
              child: CToastHost(controller: toastController),
            ),
          ],
        ),
        home: home,
      ),
    );
  }

  /// 等页面 build 内发起的标签、设备加载落地。
  Future<void> settlePage(WidgetTester tester) async {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 50)),
    );
    await tester.pumpAndSettle();
  }

  /// 以内容区尺寸挂载数据清理页面并返回容器，供用例读取页面状态。
  Future<void> pumpPage(
    WidgetTester tester, {
    DataCleanupConfig? config,
    List<String> tags = const [],
    List<Device> devices = const [],
  }) async {
    await createContainer(tester, config: config, tags: tags, devices: devices);
    await tester.pumpWidget(
      appWith(
        const Scaffold(
          body: SizedBox(width: 520, height: 460, child: DataCleanupPage()),
        ),
      ),
    );
    await settlePage(tester);
  }

  /// 经设置分区内容页的真实宿主挂载：宽屏为「分组标题 + 内容」，小屏为「顶栏 + 内容」。
  Future<void> pumpSectionPage(
    WidgetTester tester, {
    required bool embedded,
    List<String> tags = const [],
  }) async {
    setViewSize(tester, embedded ? const Size(720, 520) : const Size(400, 800));
    await createContainer(tester, tags: tags);
    await tester.pumpWidget(
      appWith(SettingsSectionContentPage(section: .dataCleanup, embedded: embedded)),
    );
    await settlePage(tester);
  }

  DataCleanupPageState state() => container.read(dataCleanupPageProvider);

  /// 切到指定分类并等待切换动画结束。
  Future<void> openCategory(WidgetTester tester, String label) async {
    await tester.tap(find.text(label));
    await tester.pumpAndSettle();
  }

  testWidgets('默认展示手动清理，可切换到设备记录清理与自动清理', (tester) async {
    await pumpPage(tester);

    expect(find.text(l10n.filterTips), findsOneWidget);
    expect(find.text(l10n.syncRecordsCleanBtn), findsNothing);

    await openCategory(tester, l10n.deviceRecordsClean);
    expect(find.text(l10n.filterTips), findsNothing);
    expect(find.text(l10n.syncRecordsCleanBtn), findsOneWidget);
    expect(find.text(l10n.optionRecordsCleanBtn), findsOneWidget);

    await openCategory(tester, l10n.autoCleanConfigTitle);
    expect(find.text(l10n.syncRecordsCleanBtn), findsNothing);
    expect(find.text(l10n.enableAutoClean), findsOneWidget);
  });

  testWidgets('标签与历史筛选一致：内联五个，其余经更多弹窗选择', (tester) async {
    await pumpPage(tester, tags: [for (var i = 1; i <= 7; i++) 't$i']);

    expect(find.text('#t5'), findsOneWidget);
    expect(find.text('#t6'), findsNothing);

    try {
      await tester.tap(find.text(l10n.more));
      await tester.pumpAndSettle();
      expect(find.text(l10n.pickTags), findsOneWidget);
      // 弹窗候选多时列表内部滚动，点选可视区内的行。
      await tester.tap(find.text('#t2').last);
      await tester.pump();
      await tester.tap(find.text(l10n.confirm).last);
      await tester.pumpAndSettle();
    } finally {
      await dialogManager.closeAll();
    }
    await tester.pumpAndSettle();

    expect(state().selectedTags, {'t2'});
    // 弹窗确认后已选项置前，未展示的候选仍不在内联区。
    expect(find.text('#t2'), findsOneWidget);
    expect(find.text('#t6'), findsNothing);
    expect(
      tester.getTopLeft(find.text('#t2')).dx,
      lessThan(tester.getTopLeft(find.text('#t1')).dx),
    );
  });

  testWidgets('日期过滤在范围与保留最近 N 天之间互斥切换', (tester) async {
    await pumpPage(tester);
    expect(find.byType(CDateRangePicker), findsOneWidget);
    expect(find.byType(CInput), findsNothing);

    await tester.tap(find.text(l10n.retainDays));
    await tester.pumpAndSettle();
    expect(find.byType(CDateRangePicker), findsNothing);
    expect(find.byType(CInput), findsOneWidget);

    await tester.enterText(find.byType(CInput), '7');
    await tester.pump();
    expect(state().saveDays, 7);
    expect(find.text(l10n.cleanDataBeforeDaysHint('7')), findsOneWidget);

    // 清空输入不抛异常，保留天数归零并隐藏范围说明。
    await tester.enterText(find.byType(CInput), '');
    await tester.pump();
    expect(tester.takeException(), isNull);
    expect(state().saveDays, 0);
    expect(find.text(l10n.cleanDataBeforeDaysHint('0')), findsNothing);

    await tester.tap(find.text(l10n.dateRange));
    await tester.pumpAndSettle();
    expect(find.byType(CDateRangePicker), findsOneWidget);
    expect(find.byType(CInput), findsNothing);
  });

  testWidgets('日期范围可选可清除', (tester) async {
    await pumpPage(tester);

    await tester.tap(find.byType(CPickerField));
    await tester.pumpAndSettle();
    await tester.tap(find.text('10'));
    await tester.pump();
    await tester.tap(find.text('20'));
    await tester.pump();
    await tester.tap(find.widgetWithText(CButton, l10n.confirm));
    await tester.pumpAndSettle();
    expect(state().startDate, endsWith('-10'));
    expect(state().endDate, endsWith('-20'));

    final clear = find.descendant(
      of: find.byType(CPickerField),
      matching: find.byIcon(Icons.close),
    );
    await tester.tap(clear);
    await tester.pumpAndSettle();
    expect(state().startDate, isNull);
    expect(state().endDate, isNull);
    expect(find.byIcon(Icons.close), findsNothing);
  });

  testWidgets('已保存的标签在候选异步加载完成后仍排在内联区首位', (tester) async {
    await pumpPage(
      tester,
      // 全字段字面量的配置可作编译期常量。
      config: const DataCleanupConfig(
        tags: ['t7'],
        devIds: [],
        contentTypes: [],
        saveTopData: true,
        removeFiles: false,
        autoClean: false,
        autoCleanFreq: DataCleanupFreq.day,
      ),
      tags: [for (var i = 1; i <= 7; i++) 't$i'],
    );

    // 页面挂载时标签尚未加载，加载完成后已保存的标签不能被截断到「更多」之后。
    expect(state().allTags, hasLength(7));
    expect(find.text('#t7'), findsOneWidget);
    expect(find.text('#t5'), findsNothing);
  });

  testWidgets('设备记录清理页提供设备 chip 行与两个危险操作，未选设备时提示', (tester) async {
    await pumpPage(tester, devices: [emptyDevice(guid: 'd1', devName: 'd1', isPaired: true)]);
    await openCategory(tester, l10n.deviceRecordsClean);

    expect(find.byType(DataCleanupDeviceChips), findsOneWidget);
    expect(find.text('d1'), findsOneWidget);
    final buttons = tester
        .widgetList<CButton>(find.widgetWithText(CButton, l10n.cleanUp))
        .toList();
    expect(buttons, hasLength(2));
    expect(
      buttons.every(
        (button) => button.tone == CButtonTone.danger && button.size == CButtonSize.sm,
      ),
      isTrue,
    );

    await tester.tap(find.widgetWithText(CButton, l10n.cleanUp).first);
    await _showToast(tester);
    expect(find.text(l10n.pleaseSelectDevices), findsOneWidget);
    await tester.pump(_toastGone);
    await tester.pumpAndSettle();
  });

  testWidgets('保存过滤器配置后以 toast 提示成功', (tester) async {
    await pumpPage(tester);

    final saveButton = find.widgetWithText(CButton, l10n.saveFilterConfig);
    await tester.ensureVisible(saveButton);
    await tester.pumpAndSettle();
    await tester.tap(saveButton);
    // 配置写库是真实异步，等到 toast 入队后再推进动画。
    await tester.runAsync(() async {
      for (var i = 0; i < 100 && toastController.items.isEmpty; i++) {
        await Future<void>.delayed(const Duration(milliseconds: 10));
      }
    });
    expect(toastController.items, isNotEmpty);
    await _showToast(tester);

    expect(find.text(l10n.saveSuccess), findsOneWidget);
    await tester.pump(_toastGone);
    await tester.pumpAndSettle();
  });

  testWidgets('手动清理动作按钮带图标并靠右排列', (tester) async {
    await pumpPage(tester);

    final saveButton = find.widgetWithText(CButton, l10n.saveFilterConfig);
    final cleanButton = find.widgetWithText(CButton, l10n.startClean);
    final actions = find.ancestor(of: saveButton, matching: find.byType(Wrap));
    expect(actions, findsOneWidget);
    await tester.ensureVisible(actions);
    await tester.pumpAndSettle();

    expect(cleanButton, findsOneWidget);
    expect(find.descendant(of: saveButton, matching: find.byType(Icon)), findsOneWidget);
    expect(find.descendant(of: cleanButton, matching: find.byType(Icon)), findsOneWidget);
    // 靠右排列：首个按钮不再贴住动作行左缘，末个按钮贴住右缘。
    final actionsRect = tester.getRect(actions);
    expect(tester.getRect(saveButton).left, greaterThan(actionsRect.left));
    expect(tester.getRect(cleanButton).right, moreOrLessEquals(actionsRect.right));
  });

  testWidgets('自动清理关闭时不展示计划配置，开启后展示', (tester) async {
    await pumpPage(tester);
    await openCategory(tester, l10n.autoCleanConfigTitle);
    expect(state().autoClean, isFalse);
    expect(find.byType(CTimePicker), findsNothing);
    expect(find.byType(CSeg), findsOneWidget);

    await tester.tap(find.byType(CSwitch));
    await tester.pumpAndSettle();
    expect(state().autoClean, isTrue);
    expect(find.byType(CTimePicker), findsOneWidget);
    final saveButton = find.widgetWithText(CButton, l10n.saveAutoCleanConfig);
    expect(find.descendant(of: saveButton, matching: find.byType(Icon)), findsOneWidget);
  });

  testWidgets('宽屏清理频率分段按内容宽度，不铺满取值区', (tester) async {
    await pumpPage(
      tester,
      config: _autoCleanConfig(DataCleanupFreq.day, '00 03 * * *'),
    );
    await openCategory(tester, l10n.autoCleanConfigTitle);

    final row = find.byType(DataCleanupFilterRow).first;
    final seg = find.descendant(of: row, matching: find.byType(CSeg));
    expect(seg, findsOneWidget);
    // 分段按内容宽度时右边缘不会贴到取值区末尾。
    expect(tester.getRect(seg).right, lessThan(tester.getRect(row).right));
  });

  testWidgets('每周回填星期并展示 chips，Cron 模式校验表达式', (tester) async {
    await pumpPage(
      tester,
      config: _autoCleanConfig(DataCleanupFreq.week, '30 03 * * 5'),
    );
    await openCategory(tester, l10n.autoCleanConfigTitle);

    expect(find.byType(CChip), findsNWidgets(7));
    expect(
      tester.widget<CChip>(find.widgetWithText(CChip, l10n.friday)).selected,
      isTrue,
    );
    expect(find.byType(CTimePicker), findsOneWidget);

    await tester.tap(find.text(l10n.daily));
    await tester.pumpAndSettle();
    expect(find.byType(CChip), findsNothing);
    expect(find.widgetWithText(CButton, l10n.upcomingExecTimes), findsNothing);

    await tester.tap(find.text('Cron'));
    await tester.pumpAndSettle();
    expect(find.byType(CTimePicker), findsNothing);
    expect(find.text(l10n.errorCronTips), findsNothing);

    await tester.enterText(find.byType(CInput), 'bad');
    await tester.pump();
    expect(state().nextExecTime, isNull);
    expect(find.text(l10n.errorCronTips), findsOneWidget);
    expect(find.byIcon(Icons.schedule), findsNothing);
    expect(find.widgetWithText(CButton, l10n.upcomingExecTimes), findsNothing);

    await tester.enterText(find.byType(CInput), '0 3 * * *');
    await tester.pump();
    expect(state().nextExecTime, isNotNull);
    expect(find.text(l10n.errorCronTips), findsNothing);
    expect(find.byIcon(Icons.schedule), findsOneWidget);

    // 表达式合法时可在浮层里预览未来 5 次执行时间。
    final upcomingButton = find.widgetWithText(CButton, l10n.upcomingExecTimes);
    expect(upcomingButton, findsOneWidget);
    await tester.ensureVisible(upcomingButton);
    await tester.pumpAndSettle();
    await tester.tap(upcomingButton);
    await tester.pumpAndSettle();

    final upcomingList = find.byKey(upcomingExecTimesListKey);
    expect(upcomingList, findsOneWidget);
    expect(
      find.descendant(
        of: upcomingList,
        matching: find.text(l10n.upcomingExecTimesTitle),
      ),
      findsOneWidget,
    );
    final timeTexts = find.descendant(
      of: upcomingList,
      matching: find.byWidgetPredicate(
        (widget) => widget is Text && _execTimePattern.hasMatch(widget.data ?? ''),
      ),
    );
    expect(timeTexts, findsNWidgets(5));
  });

  testWidgets('时间选择器确认后更新执行时间与下次执行时间', (tester) async {
    await pumpPage(
      tester,
      config: _autoCleanConfig(DataCleanupFreq.day, '0 0 * * *'),
    );
    await openCategory(tester, l10n.autoCleanConfigTitle);
    expect(find.text('00:00'), findsOneWidget);

    await tester.tap(find.byType(CPickerField));
    await tester.pumpAndSettle();
    // 时、分两列可见 00..04；同文案首列为时、末列为分。
    await tester.tap(find.text('02').first);
    await tester.pump();
    await tester.tap(find.text('03').last);
    await tester.pump();
    await tester.tap(find.widgetWithText(CButton, l10n.confirm));
    await tester.pumpAndSettle();

    expect(state().selectedHour, '02');
    expect(state().selectedMinute, '03');
    expect(find.text('02:03'), findsOneWidget);
    expect(state().nextExecTime!.hour, 2);
    expect(state().nextExecTime!.minute, 3);
  });

  testWidgets('宽屏维度行标签在左，小屏标签在上', (tester) async {
    await pumpPage(tester, devices: [emptyDevice(guid: 'd1', devName: 'd1', isPaired: true)]);

    // 标签在 chip 首行的行高内、位于 chip 左侧；长文案的标签会换行，不断言底边。
    final wideLabel = tester.getRect(find.text(l10n.filterByDevice));
    final wideChip = tester.getRect(find.byType(CChip).first);
    expect(wideLabel.right, lessThanOrEqualTo(wideChip.left));
    expect(wideLabel.top, greaterThanOrEqualTo(wideChip.top));
    expect(wideLabel.top, lessThan(wideChip.bottom));

    setViewSize(tester, const Size(400, 800));
    await tester.pumpAndSettle();

    final compactLabel = tester.getTopLeft(find.text(l10n.filterByDevice));
    final compactChip = tester.getTopLeft(find.byType(CChip).first);
    expect(compactLabel.dy, lessThan(compactChip.dy));
    expect(compactLabel.dx, compactChip.dx);
  });

  testWidgets('宽屏嵌入设置分区：分组标题下方为分段切换，内容在其下独立滚动', (tester) async {
    await pumpSectionPage(tester, embedded: true);

    expect(tester.takeException(), isNull);
    // 分组标题与清理按钮同文案，按控件类型区分。
    final label = tester.getBottomLeft(find.byType(SettingGroupLabel));
    // 页面级分类切换是首个分段控件；手动清理内的日期模式切换在其后。
    final seg = tester.getRect(find.byType(CSeg).first);
    expect(label.dy, lessThanOrEqualTo(seg.top));
    final content = tester.getRect(find.byType(ManualCleanView));
    expect(content.top, greaterThanOrEqualTo(seg.bottom));
    expect(content.bottom, lessThanOrEqualTo(520));
    expect(find.text(l10n.filterTips), findsOneWidget);
  });

  testWidgets('小屏设置二级页：顶栏下方为分段切换与内容', (tester) async {
    await pumpSectionPage(tester, embedded: false);

    expect(tester.takeException(), isNull);
    final appBar = tester.getRect(find.byType(CAppBar));
    // 页面级分类切换是首个分段控件；手动清理内的日期模式切换在其后。
    final seg = tester.getRect(find.byType(CSeg).first);
    expect(seg.top, greaterThanOrEqualTo(appBar.bottom));
    expect(find.text(l10n.filterTips), findsOneWidget);

    await openCategory(tester, l10n.autoCleanConfigTitle);
    expect(find.text(l10n.enableAutoClean), findsOneWidget);
  });
}
