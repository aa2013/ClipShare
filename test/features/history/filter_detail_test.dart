import 'package:clipshare/core/database/tables/app_info.dart';
import 'package:clipshare/core/database/tables/device.dart';
import 'package:clipshare/features/history/widgets/filter/filter_detail.dart';
import 'package:clipshare/l10n/l10n.dart';
import 'package:clipshare/shared/models/history/search_filter.dart';
import 'package:clipshare_ui/clipshare_ui.dart';
import 'package:flutter/gestures.dart'
    show PointerDeviceKind;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

/// 生成指定数量的测试设备，名称与 guid 均为 d1..dN。
List<Device> _devices(int count) {
  return [
    for (var i = 1; i <= count; i++)
      emptyDevice(guid: 'd$i', devName: 'd$i'),
  ];
}

/// 生成来源数据：a1..aN 交替归属 d1/d2。
List<AppInfo> _sources(int count) {
  return [
    for (var i = 1; i <= count; i++)
      AppInfo(
        id: i,
        appId: 'pkg$i',
        devId: i.isOdd ? 'd1' : 'd2',
        name: 'a$i',
        iconB64: '',
      ),
  ];
}

/// 持有筛选草稿的受控宿主，模拟真实页面对表单的回写。
class _FormHost extends StatefulWidget {
  final SearchFilter initial;
  final List<Device> devices;
  final List<String> tags;
  final List<AppInfo> sources;
  final ValueChanged<SearchFilter>? onValue;

  const _FormHost({
    required this.initial,
    required this.devices,
    this.tags = const [],
    this.sources = const [],
    this.onValue,
  });

  @override
  State<_FormHost> createState() => _FormHostState();
}

class _FormHostState extends State<_FormHost> {
  late SearchFilter _value;

  @override
  void initState() {
    super.initState();
    _value = widget.initial;
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      theme: CTheme.light(material: const CMaterialConfig(useBlur: false)),
      home: Scaffold(
        body: SingleChildScrollView(
          child: SizedBox(
            width: 600,
            child: FilterDetail(
              value: _value,
              devices: widget.devices,
              tags: widget.tags,
              sources: widget.sources,
              onChanged: (next) {
                setState(() => _value = next);
                widget.onValue?.call(next);
              },
            ),
          ),
        ),
      ),
    );
  }
}

/// 挂载表单宿主并回传每次条件变化。
Future<void> _pumpForm(
  WidgetTester tester, {
  required SearchFilter value,
  required void Function(SearchFilter) onValue,
  List<Device> devices = const [],
  List<String> tags = const [],
  List<AppInfo> sources = const [],
}) {
  return tester.pumpWidget(
    _FormHost(
      initial: value,
      devices: devices,
      tags: tags,
      sources: sources,
      onValue: onValue,
    ),
  );
}

void main() {
  testWidgets('设备/标签 chip 至多展示五个，超出时出现更多按钮', (tester) async {
    await _pumpForm(
      tester,
      value: SearchFilter(),
      onValue: (_) {},
      devices: _devices(6),
    );

    for (var i = 1; i <= 5; i++) {
      expect(find.text('d$i'), findsOneWidget);
    }
    expect(find.text('d6'), findsNothing);
    expect(find.text(l10n.more), findsOneWidget);

    // 候选不超过五个时不出现更多按钮。
    await _pumpForm(
      tester,
      value: SearchFilter(),
      onValue: (_) {},
      devices: _devices(5),
    );
    expect(find.text(l10n.more), findsNothing);
  });

  testWidgets('打开面板时已生效的筛选条件置前展示', (tester) async {
    await _pumpForm(
      tester,
      value: SearchFilter(devIds: {'d6'}),
      onValue: (_) {},
      devices: _devices(6),
    );

    expect(find.text('d6'), findsOneWidget);
    expect(find.text('d5'), findsNothing);
    expect(
      tester.getTopLeft(find.text('d6')).dx,
      lessThan(tester.getTopLeft(find.text('d1')).dx),
    );
  });

  testWidgets('弹窗确定后已选项置前，仍只展示五个；直接点 chip 位置不变', (tester) async {
    var value = SearchFilter();
    await _pumpForm(
      tester,
      value: value,
      onValue: (next) => value = next,
      devices: _devices(6),
    );

    await tester.tap(find.text(l10n.more));
    await tester.pumpAndSettle();
    expect(find.text(l10n.pickDevices), findsOneWidget);

    // 弹窗内勾选第六个设备并确定。
    await tester.tap(find.text('d6'));
    await tester.pump();
    await tester.tap(find.text(l10n.confirm).last);
    await tester.pumpAndSettle();

    expect(value.devIds, {'d6'});
    // 已选置前：d6 排最前，d5 被挤出内联展示。
    expect(find.text('d6'), findsOneWidget);
    expect(find.text('d5'), findsNothing);
    expect(
      tester.getTopLeft(find.text('d6')).dx,
      lessThan(tester.getTopLeft(find.text('d1')).dx),
    );

    // 直接点击 chip 只切换选中态，不改变已展示位置。
    await tester.tap(find.text('d2'));
    await tester.pump();
    expect(value.devIds, {'d6', 'd2'});
    expect(
      tester.getTopLeft(find.text('d1')).dx,
      lessThan(tester.getTopLeft(find.text('d2')).dx),
    );
    expect(
      tester.getTopLeft(find.text('d6')).dx,
      lessThan(tester.getTopLeft(find.text('d1')).dx),
    );

    // 弹窗再次确认后，所有已选项（含直接点选）统一排到前面。
    await tester.tap(find.text(l10n.more));
    await tester.pumpAndSettle();
    await tester.tap(find.text(l10n.confirm).last);
    await tester.pumpAndSettle();
    expect(
      tester.getTopLeft(find.text('d2')).dx,
      lessThan(tester.getTopLeft(find.text('d1')).dx),
    );
  });

  testWidgets('来源弹窗按设备分组，确定后已选来源置前', (tester) async {
    var value = SearchFilter();
    await _pumpForm(
      tester,
      value: value,
      onValue: (next) => value = next,
      devices: _devices(2),
      sources: _sources(6),
    );

    expect(find.text(l10n.more), findsOneWidget);
    await tester.tap(find.text(l10n.more));
    await tester.pumpAndSettle();
    expect(find.text(l10n.pickSource), findsOneWidget);
    // 本机分组标题只展示设备名，不追加「本机」后缀。
    expect(
      find.descendant(of: find.byType(CPickerDialog), matching: find.text('d1')),
      findsOneWidget,
    );
    expect(find.text('d1 · ${l10n.selfDeviceName}'), findsNothing);
    expect(find.text('d2'), findsWidgets);
    expect(find.text('a6'), findsOneWidget);

    // 分组较多时列表内部滚动，先把目标行滚入可视区再点击。
    await tester.ensureVisible(find.text('a6'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('a6'));
    await tester.pump();
    await tester.tap(find.text(l10n.confirm).last);
    await tester.pumpAndSettle();

    expect(value.appIds, {'pkg6'});
    expect(find.text('a6'), findsOneWidget);
    expect(
      tester.getTopLeft(find.text('a6')).dx,
      lessThan(tester.getTopLeft(find.text('a1')).dx),
    );
  });

  testWidgets('来源弹窗内悬停副行后切换不残留提示', (tester) async {
    await _pumpForm(
      tester,
      value: SearchFilter(),
      onValue: (_) {},
      devices: _devices(2),
      sources: _sources(6),
    );

    await tester.tap(find.text(l10n.more));
    await tester.pumpAndSettle();

    final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
    await mouse.addPointer(location: Offset.zero);
    addTearDown(mouse.removePointer);

    final firstSub = find.text('pkg1').first;
    final secondSub = find.text('pkg2').first;
    await mouse.moveTo(tester.getCenter(firstSub));
    await tester.pump(const Duration(milliseconds: 200));
    expect(tester.takeException(), isNull);

    await mouse.moveTo(tester.getCenter(secondSub));
    await tester.pump(const Duration(milliseconds: 200));
    expect(tester.takeException(), isNull);
  });

  testWidgets('同步状态三态互斥', (tester) async {
    var value = SearchFilter();
    await _pumpForm(
      tester,
      value: value,
      onValue: (next) => value = next,
    );

    await tester.tap(find.text(l10n.synced));
    await tester.pump();
    expect(value.onlySynced, isTrue);
    expect(value.onlyNoSync, isFalse);

    await tester.tap(find.text(l10n.unsynced));
    await tester.pump();
    expect(value.onlySynced, isFalse);
    expect(value.onlyNoSync, isTrue);

    await tester.tap(find.text(l10n.all));
    await tester.pump();
    expect(value.onlySynced, isFalse);
    expect(value.onlyNoSync, isFalse);
  });

  testWidgets('来源 chip 点选切换且不显示移除图标', (tester) async {
    var value = SearchFilter();
    await _pumpForm(
      tester,
      value: value,
      onValue: (next) => value = next,
      sources: _sources(2),
    );

    await tester.tap(find.text('a1'));
    await tester.pump();
    expect(value.appIds, {'pkg1'});
    // 选中态仅由 chip 底色表达，不出现尾部关闭图标。
    expect(find.byIcon(Icons.close), findsNothing);

    await tester.tap(find.text('a1'));
    await tester.pump();
    expect(value.appIds, isEmpty);
  });

  testWidgets('来源分组标题只展示设备名，不追加本机后缀', (tester) async {
    final devices = [
      emptyDevice(guid: 'd1', devName: 'desktop', customName: '我的主机'),
      emptyDevice(guid: 'd2', devName: 'd2'),
    ];
    await _pumpForm(
      tester,
      value: SearchFilter(),
      onValue: (_) {},
      devices: devices,
      sources: _sources(6),
    );

    await tester.tap(find.text(l10n.more));
    await tester.pumpAndSettle();

    final picker = find.byType(CPickerDialog);
    expect(
      find.descendant(of: picker, matching: find.text('我的主机')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: picker, matching: find.text('我的主机 · ${l10n.selfDeviceName}')),
      findsNothing,
    );
  });

  testWidgets('大屏表单内日期范围贴合内容宽度', (tester) async {
    await _pumpForm(
      tester,
      value: SearchFilter(),
      onValue: (_) {},
    );

    final formWidth = tester.getSize(find.byType(FilterDetail)).width;
    final fieldWidth = tester.getSize(find.byType(CPickerField)).width;
    expect(fieldWidth, lessThan(formWidth));
  });

  testWidgets('小屏表单内日期范围撑满一行', (tester) async {
    // 屏幕缩到紧凑阈值内，表单按小屏规则撑满日期范围。
    tester.view.physicalSize = const Size(400, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await _pumpForm(
      tester,
      value: SearchFilter(),
      onValue: (_) {},
    );

    final formWidth = tester.getSize(find.byType(FilterDetail)).width;
    final fieldWidth = tester.getSize(find.byType(CPickerField)).width;
    expect(fieldWidth, formWidth);
  });
}
