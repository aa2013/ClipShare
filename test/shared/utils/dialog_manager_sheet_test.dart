import 'package:clipshare/shared/utils/dialog.dart';
import 'package:clipshare_ui/clipshare_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

/// 测试宿主：为面板 API 提供合法 context。
class _SheetHost extends StatefulWidget {
  const _SheetHost();

  @override
  State<_SheetHost> createState() => _SheetHostState();
}

class _SheetHostState extends State<_SheetHost> {
  @override
  Widget build(BuildContext context) {
    return const Scaffold(body: Center(child: Text('sheet-host')));
  }
}

/// 打开正文为 [text] 的底部面板。
DialogController _openSheet(
  BuildContext context,
  String text, {
  bool dismissible = true,
}) {
  return dialogManager.sheet(
    context,
    dismissible: dismissible,
    builder: (context, open, onClose) => CSheet(
      open: open,
      onClose: onClose,
      child: Text(text),
    ),
  );
}

CSheet _sheetOf(WidgetTester tester) {
  return tester.widget<CSheet>(find.byType(CSheet));
}

/// 触发一次系统返回键，返回是否被路由栈消费。
Future<bool> _pressBack(WidgetTester tester) async {
  final dynamic appState = tester.state(find.byType(WidgetsApp));
  return appState.didPopRoute();
}

/// 注册面板用例：渲染宿主后执行 [body]，无论断言是否通过都关闭存活面板。
/// 遗留的面板控制器会让后续用例的 closeAll 卡在等待上。
void _sheetTest(
  String name,
  Future<void> Function(WidgetTester tester, _SheetHostState state) body,
) {
  testWidgets(name, (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: CTheme.light(material: const CMaterialConfig(useBlur: false)),
        home: const _SheetHost(),
      ),
    );
    final state = tester.state<_SheetHostState>(find.byType(_SheetHost));
    try {
      await body(tester, state);
    } finally {
      await dialogManager.closeAll();
      await tester.pumpAndSettle();
    }
  });
}

void main() {
  _sheetTest('打开后面板可见，路由遮罩不着色、遮罩由面板自身绘制', (tester, state) async {
    _openSheet(state.context, 'sheet-body');
    await tester.pumpAndSettle();

    expect(find.text('sheet-body'), findsOneWidget);
    expect(_sheetOf(tester).open, isTrue);
    // 遮罩色完全透明时路由遮罩不着色
    expect(tester.widget<ModalBarrier>(find.byType(ModalBarrier).last).color,
        isNull);
  });

  _sheetTest('点击遮罩：先收起面板播放退场，动画结束后才关闭路由', (tester, state) async {
    final dialog = _openSheet(state.context, 'sheet-body');
    await tester.pumpAndSettle();

    await tester.tapAt(const Offset(5, 5));
    await tester.pump();

    expect(_sheetOf(tester).open, isFalse);
    expect(dialog.closed, isFalse);

    await tester.pumpAndSettle();

    expect(find.byType(CSheet), findsNothing);
    expect(dialog.closed, isTrue);
  });

  _sheetTest('退场期间重复点击不会再次触发关闭', (tester, state) async {
    final dialog = _openSheet(state.context, 'sheet-body');
    await tester.pumpAndSettle();

    await tester.tapAt(const Offset(5, 5));
    await tester.pump();
    await tester.tapAt(const Offset(5, 5));
    await tester.pumpAndSettle();

    expect(dialog.closed, isTrue);
    expect(find.byType(CSheet), findsNothing);
  });

  _sheetTest('返回键同样先播退场动画再关闭', (tester, state) async {
    final dialog = _openSheet(state.context, 'sheet-body');
    await tester.pumpAndSettle();

    final handled = await _pressBack(tester);
    await tester.pump();

    expect(handled, isTrue);
    expect(_sheetOf(tester).open, isFalse);
    expect(dialog.closed, isFalse);

    await tester.pumpAndSettle();
    expect(dialog.closed, isTrue);
  });

  _sheetTest('面板关闭后返回键不再被拦截', (tester, state) async {
    _openSheet(state.context, 'sheet-body');
    await tester.pumpAndSettle();
    await _pressBack(tester);
    await tester.pumpAndSettle();

    // 首页是路由栈底，返回无处可去
    expect(await _pressBack(tester), isFalse);
  });

  _sheetTest('dismissible 为 false 时遮罩点击与返回键都不关闭，控制器仍可关闭', (tester, state) async {
    final dialog = _openSheet(state.context, 'sheet-body', dismissible: false);
    await tester.pumpAndSettle();

    await tester.tapAt(const Offset(5, 5));
    await _pressBack(tester);
    await tester.pumpAndSettle();

    expect(_sheetOf(tester).open, isTrue);
    expect(_sheetOf(tester).onClose, isNull);
    expect(dialog.closed, isFalse);

    await dialog.close();
    await tester.pumpAndSettle();
    expect(dialog.closed, isTrue);
    expect(find.byType(CSheet), findsNothing);
  });

  _sheetTest('closeAll 能直接关闭底部面板', (tester, state) async {
    final dialog = _openSheet(state.context, 'sheet-body');
    await tester.pumpAndSettle();

    await dialogManager.closeAll();
    await tester.pumpAndSettle();

    expect(dialog.closed, isTrue);
    expect(find.byType(CSheet), findsNothing);
  });
}
