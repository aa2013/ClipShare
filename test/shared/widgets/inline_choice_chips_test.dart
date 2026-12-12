import 'package:clipshare/l10n/l10n.dart';
import 'package:clipshare/shared/widgets/base/inline_choice_chips.dart';
import 'package:clipshare_ui/clipshare_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

/// 生成 a1..aN 的平铺候选项，键为 k1..kN。
List<CPickerOption> _options(int count) {
  return [
    for (var i = 1; i <= count; i++)
      CPickerOption(key: 'k$i', label: 'a$i'),
  ];
}

/// 「更多」弹窗的打开函数签名。
typedef _OpenPicker = Future<List<String>?> Function(
  BuildContext context,
  Set<String> selected,
);

/// 持有选中集合的受控宿主，模拟真实页面对 chip 组的回写。
class _Host extends StatefulWidget {
  final List<CPickerOption> options;
  final Set<String> initial;
  final void Function(Set<String>) onValue;
  final _OpenPicker? openPicker;
  final bool creatable;

  const _Host({
    required this.options,
    required this.initial,
    required this.onValue,
    this.openPicker,
    this.creatable = false,
  });

  @override
  State<_Host> createState() => _HostState();
}

class _HostState extends State<_Host> {
  late Set<String> _selected;

  @override
  void initState() {
    super.initState();
    _selected = widget.initial;
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      theme: CTheme.light(material: const CMaterialConfig(useBlur: false)),
      home: Scaffold(
        body: SizedBox(
          width: 600,
          child: InlineChoiceChips(
            options: widget.options,
            selected: _selected,
            onChanged: (next) {
              setState(() => _selected = next);
              widget.onValue(next);
            },
            pickerTitle: l10n.pickTags,
            openPicker: widget.openPicker,
            creatable: widget.creatable,
            createLabelBuilder: (name) => l10n.createNamed(name),
            createdLabelBuilder: (name) => '#$name',
          ),
        ),
      ),
    );
  }
}

/// 挂载受控宿主并回传每次选中集合变化。
Future<void> _pumpHost(
  WidgetTester tester, {
  required void Function(Set<String>) onValue,
  List<CPickerOption> options = const [],
  Set<String> initial = const {},
  _OpenPicker? openPicker,
  bool creatable = false,
}) {
  return tester.pumpWidget(
    _Host(
      options: options,
      initial: initial,
      onValue: onValue,
      openPicker: openPicker,
      creatable: creatable,
    ),
  );
}

void main() {
  testWidgets('候选项至多展示五个，超出时出现更多按钮', (tester) async {
    await _pumpHost(tester, options: _options(6), onValue: (_) {});

    for (var i = 1; i <= 5; i++) {
      expect(find.text('a$i'), findsOneWidget);
    }
    expect(find.text('a6'), findsNothing);
    expect(find.text(l10n.more), findsOneWidget);

    // 候选不超过五个时不出现更多按钮。
    await _pumpHost(tester, options: _options(5), onValue: (_) {});
    expect(find.text(l10n.more), findsNothing);
  });

  testWidgets('打开时已选中的候选项置前展示', (tester) async {
    await _pumpHost(
      tester,
      options: _options(6),
      initial: {'k6'},
      onValue: (_) {},
    );

    expect(find.text('a6'), findsOneWidget);
    expect(find.text('a5'), findsNothing);
    expect(
      tester.getTopLeft(find.text('a6')).dx,
      lessThan(tester.getTopLeft(find.text('a1')).dx),
    );
  });

  testWidgets('候选项延后到达时，其中已选中的仍置前展示', (tester) async {
    // 标签、设备等候选常在挂载后才异步加载完成。
    await _pumpHost(tester, initial: {'k6'}, onValue: (_) {});
    expect(find.byType(CChip), findsNothing);

    await _pumpHost(tester, options: _options(7), initial: {'k6'}, onValue: (_) {});

    expect(find.text('a6'), findsOneWidget);
    expect(find.text('a5'), findsNothing);
    expect(
      tester.getTopLeft(find.text('a6')).dx,
      lessThan(tester.getTopLeft(find.text('a1')).dx),
    );
  });

  testWidgets('点选 chip 回写完整选中集合且不改变展示位置', (tester) async {
    Set<String>? value;
    await _pumpHost(
      tester,
      options: _options(3),
      initial: {'k1'},
      onValue: (next) => value = next,
    );

    await tester.tap(find.text('a2'));
    await tester.pump();
    expect(value, {'k1', 'k2'});

    await tester.tap(find.text('a1'));
    await tester.pump();
    expect(value, {'k2'});
    // 直接点选只切换选中态，a1 仍在首位。
    expect(
      tester.getTopLeft(find.text('a1')).dx,
      lessThan(tester.getTopLeft(find.text('a2')).dx),
    );
  });

  testWidgets('弹窗确定后已选项置前且仍只展示五个', (tester) async {
    Set<String>? value;
    await _pumpHost(
      tester,
      options: _options(6),
      onValue: (next) => value = next,
    );

    await tester.tap(find.text(l10n.more));
    await tester.pumpAndSettle();
    expect(find.text(l10n.pickTags), findsOneWidget);
    await tester.tap(find.text('a6'));
    await tester.pump();
    await tester.tap(find.text(l10n.confirm).last);
    await tester.pumpAndSettle();

    expect(value, {'k6'});
    expect(find.text('a6'), findsOneWidget);
    // a6 置前后 a5 被挤出内联展示。
    expect(find.text('a5'), findsNothing);
    expect(
      tester.getTopLeft(find.text('a6')).dx,
      lessThan(tester.getTopLeft(find.text('a1')).dx),
    );
  });

  testWidgets('弹窗取消时保持原选中集合', (tester) async {
    var calls = 0;
    await _pumpHost(
      tester,
      options: _options(6),
      initial: {'k1'},
      onValue: (_) => calls++,
    );

    await tester.tap(find.text(l10n.more));
    await tester.pumpAndSettle();
    // 弹窗覆盖在 chip 行之上，同文案的候选取弹窗内的那一个。
    await tester.tap(find.text('a2').last);
    await tester.pump();
    await tester.tap(find.text(l10n.dialogCancelText).last);
    await tester.pumpAndSettle();

    expect(calls, 0);
    expect(find.text('a1'), findsOneWidget);
    expect(find.text('a6'), findsNothing);
  });

  testWidgets('自定义弹窗的确认结果回写并置前', (tester) async {
    Set<String>? value;
    await _pumpHost(
      tester,
      options: _options(6),
      onValue: (next) => value = next,
      openPicker: (context, selected) async => ['k6', 'k2'],
    );

    await tester.tap(find.text(l10n.more));
    await tester.pumpAndSettle();

    // 自定义弹窗接管后不再出现平铺弹窗，自定义结果直接生效。
    expect(find.text(l10n.pickTags), findsNothing);
    expect(value, {'k6', 'k2'});
    // 已选项按候选顺序整体置前，a5 被挤出内联展示。
    final unselected = tester.getTopLeft(find.text('a1')).dx;
    expect(tester.getTopLeft(find.text('a2')).dx, lessThan(unselected));
    expect(tester.getTopLeft(find.text('a6')).dx, lessThan(unselected));
    expect(find.text('a5'), findsNothing);
  });

  testWidgets('弹窗内新建的选项成为会话候选并保持选中', (tester) async {
    Set<String>? value;
    // 候选超过内联上限才会出现「更多」入口。
    await _pumpHost(
      tester,
      options: _options(6),
      onValue: (next) => value = next,
      creatable: true,
    );

    await tester.tap(find.text(l10n.more));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(CTextField), 'new');
    await tester.pump();
    await tester.tap(find.text(l10n.createNamed('new')));
    await tester.pump();
    await tester.tap(find.text(l10n.confirm).last);
    await tester.pumpAndSettle();

    expect(value, {'new'});
    expect(find.text('#new'), findsOneWidget);

    // 再次打开弹窗时新建项仍在候选中。
    await tester.tap(find.text(l10n.more));
    await tester.pumpAndSettle();
    expect(find.text('#new'), findsWidgets);
    await tester.tap(find.text(l10n.confirm).last);
    await tester.pumpAndSettle();
    expect(value, {'new'});
  });

  testWidgets('无候选项时展示空态', (tester) async {
    await _pumpHost(tester, onValue: (_) {});

    expect(find.text(l10n.emptyData), findsOneWidget);
    expect(find.byType(CChip), findsNothing);
  });
}
