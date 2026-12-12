import 'package:clipshare/shared/widgets/dialogs/multi_select_dialog.dart';
import 'package:clipshare_ui/clipshare_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

/// 点击行尾空白处时距右边缘的内缩量。
const _edgeInset = 4.0;

/// 确认回调的空实现，仅用于构造弹窗内容。
void _noop(List<String> values) {}

/// 按类型定位选项控件。
Finder get _options => find.byWidgetPredicate((widget) => widget is CCheckbox);

/// 构造三个选项的多选弹窗内容，默认只预选第二项。
Widget _buildContent() {
  return const MultiSelectDialogContent<String>(
    title: '选择备份恢复项',
    selections: [
      CheckboxData(value: 'a', text: '配置'),
      CheckboxData(value: 'b', text: '历史记录'),
      CheckboxData(value: 'c', text: '规则'),
    ],
    initialSelectedValues: ['b'],
    onConfirmed: _noop,
  );
}

/// 以弹窗宿主尺寸渲染弹窗内容。
Future<void> _pump(WidgetTester tester) async {
  await tester.pumpWidget(
    MaterialApp(
      theme: CTheme.light(material: const CMaterialConfig(useBlur: false)),
      home: Scaffold(body: Center(child: _buildContent())),
    ),
  );
  await tester.pumpAndSettle();
}

/// 读取弹窗正文的矩形，选项在其内纵向排列。
Rect _bodyRect(WidgetTester tester) {
  return tester.getRect(find.byType(SingleChildScrollView));
}

/// 读取指定序号选项的选中状态。
bool _isChecked(WidgetTester tester, int index) {
  final checkbox = tester.widget<CCheckbox>(_options.at(index));
  return checkbox.checked ?? false;
}

void main() {
  testWidgets('每个选项铺满弹窗正文一行', (tester) async {
    await _pump(tester);

    expect(_options, findsNWidgets(3));
    final bodyWidth = _bodyRect(tester).width;
    for (final element in _options.evaluate()) {
      final option = find.byElementPredicate((e) => e == element);
      expect(tester.getSize(option).width, bodyWidth);
    }
  });

  testWidgets('点击选项行尾空白处切换选中', (tester) async {
    await _pump(tester);
    final first = _options.at(0);
    final tapX = _bodyRect(tester).right - _edgeInset;
    // 落点位于标签右侧的空白处，而非选项自身的内容区域。
    expect(tapX, greaterThan(tester.getRect(find.text('配置')).right));
    expect(_isChecked(tester, 0), isFalse);

    await tester.tapAt(Offset(tapX, tester.getCenter(first).dy));
    await tester.pumpAndSettle();
    expect(_isChecked(tester, 0), isTrue);
  });
}
