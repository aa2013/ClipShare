import 'package:clipshare/shared/widgets/base/multi_drawer.dart';
import 'package:clipshare_ui/clipshare_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

/// 抽屉测试替身：只在 initState 快照一次入参，模拟详情抽屉的本地快照。
class _SnapshotDrawer extends StatefulWidget {
  final String value;

  const _SnapshotDrawer({required this.value});

  @override
  State<_SnapshotDrawer> createState() => _SnapshotDrawerState();
}

class _SnapshotDrawerState extends State<_SnapshotDrawer> {
  late final String _snapshot;

  @override
  void initState() {
    super.initState();
    _snapshot = widget.value;
  }

  @override
  Widget build(BuildContext context) {
    return Text('snapshot:$_snapshot');
  }
}

void main() {
  testWidgets('关闭旧抽屉期间打开新抽屉，不复用旧抽屉的状态', (tester) async {
    final controller = MultiDrawerController();
    await tester.pumpWidget(
      MaterialApp(
        theme: CTheme.light(material: const CMaterialConfig(useBlur: false)),
        home: Scaffold(
          body: Stack(
            children: [
              const Positioned.fill(child: Text('list')),
              MultiDrawer(controller: controller, width: 400),
            ],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    controller.push(const _SnapshotDrawer(value: 'A'), () => true);
    await tester.pumpAndSettle();
    expect(find.text('snapshot:A'), findsOneWidget);

    // 关闭 A 走退场动画与延时移除，期间列表可点击并压入 B
    final popFuture = controller.popWithAnimation();
    await tester.pump(const Duration(milliseconds: 50));
    controller.push(const _SnapshotDrawer(value: 'B'), () => true);
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump(const Duration(milliseconds: 300));
    await popFuture;
    await tester.pumpAndSettle();

    expect(find.text('snapshot:B'), findsOneWidget);
    expect(find.text('snapshot:A'), findsNothing);
  });
}
