import 'dart:async';

import 'package:clipshare/shared/widgets/base/multi_drawer.dart';
import 'package:clipshare_ui/clipshare_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../helpers/frame_counter.dart';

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

/// 搭建带抽屉宿主的页面。
Widget _buildApp(MultiDrawerController controller, {Duration? duration}) {
  return MaterialApp(
    theme: CTheme.light(material: const CMaterialConfig(useBlur: false)),
    home: Scaffold(
      body: Stack(
        children: [
          const Positioned.fill(child: Text('list')),
          MultiDrawer(controller: controller, width: 400, duration: duration),
        ],
      ),
    ),
  );
}

/// 搭建带背景快照边界与可切换抽屉宿主的页面，模拟布局切换重建宿主。
Widget _buildToggleHostApp(MultiDrawerController controller, bool showHost) {
  return MaterialApp(
    theme: CTheme.light(material: const CMaterialConfig(useBlur: false)),
    builder: (context, child) => CBackdropSnapshotBoundary(
      child: child ?? const SizedBox.shrink(),
    ),
    home: Scaffold(
      body: Stack(
        children: [
          const Positioned.fill(child: Text('list')),
          if (showHost) MultiDrawer(controller: controller, width: 400),
        ],
      ),
    ),
  );
}

/// 按步推进时钟的单步时长与步数上限。
const _pumpStep = Duration(milliseconds: 100);
const _pumpUntilMaxSteps = 30;

/// 遮罩是否处于不拦截指针状态：抽屉宿主内没有遮罩层，
/// 或包住遮罩点击区的 IgnorePointer 已放行。
bool _scrimIgnored(WidgetTester tester) {
  final scrim = find.byType(CScrimBackdrop);
  if (scrim.evaluate().isEmpty) {
    return true;
  }
  final ignoring = find.ancestor(of: scrim, matching: find.byType(IgnorePointer)).first;
  return tester.widget<IgnorePointer>(ignoring).ignoring;
}

/// 当前遮罩层的进场进度；宿主已收起时为 null。
double? _scrimProgress(WidgetTester tester) {
  final scrim = find.byType(CScrimBackdrop);
  if (scrim.evaluate().isEmpty) {
    return null;
  }
  return tester.widget<CScrimBackdrop>(scrim).progress;
}

/// 按固定步长推进时钟直到 [condition] 成立，超过步数上限判失败。
///
/// 抽屉退场后的延时移除是纯定时器，pumpAndSettle 不会推进它。
Future<void> _pumpUntil(WidgetTester tester, bool Function() condition) async {
  for (var i = 0; i < _pumpUntilMaxSteps && !condition(); i++) {
    await tester.pump(_pumpStep);
  }
  expect(condition(), isTrue);
}

void main() {
  testWidgets('点击遮罩关闭最后一个抽屉后遮罩复位且不再拦截点击', (tester) async {
    final controller = MultiDrawerController();
    await tester.pumpWidget(_buildToggleHostApp(controller, true));
    await tester.pumpAndSettle();

    controller.push(const _SnapshotDrawer(value: 'A'), () => true);
    await tester.pumpAndSettle();
    expect(find.text('snapshot:A'), findsOneWidget);

    // 点击抽屉外的空白处关闭最后一条
    await tester.tapAt(const Offset(100, 300));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();

    expect(controller.isEmpty, isTrue);
    expect(find.text('snapshot:A'), findsNothing);
    expect(_scrimIgnored(tester), isTrue);
  });

  testWidgets('宿主重建后按已有栈恢复抽屉与遮罩，可正常点击空白关闭', (tester) async {
    final controller = MultiDrawerController();
    await tester.pumpWidget(_buildToggleHostApp(controller, true));
    await tester.pumpAndSettle();

    controller.push(const _SnapshotDrawer(value: 'A'), () => true);
    await tester.pumpAndSettle();
    expect(find.text('snapshot:A'), findsOneWidget);

    // 布局切换：宿主卸载再挂载，控制器栈仍保留旧抽屉
    await tester.pumpWidget(_buildToggleHostApp(controller, false));
    await tester.pumpAndSettle();
    expect(find.text('snapshot:A'), findsNothing);

    await tester.pumpWidget(_buildToggleHostApp(controller, true));
    await tester.pumpAndSettle();
    expect(find.text('snapshot:A'), findsOneWidget);
    expect(controller.length, 1);
    expect(_scrimIgnored(tester), isFalse);

    // 新宿主可直接点击空白关闭残留抽屉，遮罩与栈一起清空
    await tester.tapAt(const Offset(100, 300));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();

    expect(controller.isEmpty, isTrue);
    expect(find.text('snapshot:A'), findsNothing);
    expect(_scrimIgnored(tester), isTrue);
  });

  testWidgets('瞬态浮层收起等待期间连续压入抽屉，完成后按栈对齐并可逐层关闭', (tester) async {
    final controller = MultiDrawerController();
    late BuildContext hostContext;
    await tester.pumpWidget(
      MaterialApp(
        theme: CTheme.light(material: const CMaterialConfig(useBlur: false)),
        builder: (context, child) => CBackdropSnapshotBoundary(
          child: child ?? const SizedBox.shrink(),
        ),
        home: Scaffold(
          body: Builder(
            builder: (context) {
              hostContext = context;
              return Stack(
                children: [
                  const Positioned.fill(child: Text('list')),
                  MultiDrawer(controller: controller, width: 400),
                ],
              );
            },
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await CContextMenuPanel.show(
      hostContext,
      globalPosition: const Offset(100, 100),
      entries: [
        CMenuEntry.item(
          label: 'Open drawers',
          onTap: () {
            controller.push(const _SnapshotDrawer(value: 'A'), () => true);
            controller.push(const _SnapshotDrawer(value: 'B'), () => true);
          },
        ),
      ],
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Open drawers'));
    await tester.pumpAndSettle();

    expect(controller.length, 2);
    expect(find.text('snapshot:B'), findsOneWidget);

    // 第一次点空白收起顶层 B，下层 A 仍有对应动画条目可见
    await tester.tapAt(const Offset(100, 300));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump(const Duration(milliseconds: 300));
    expect(controller.length, 1);
    expect(find.text('snapshot:A'), findsOneWidget);
    expect(find.text('snapshot:B'), findsNothing);

    // 第二次点空白关闭 A，遮罩复位且不再拦截
    await tester.tapAt(const Offset(100, 300));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump(const Duration(milliseconds: 300));
    expect(controller.isEmpty, isTrue);
    expect(find.text('snapshot:A'), findsNothing);
    expect(_scrimIgnored(tester), isTrue);
  });
  testWidgets('关闭旧抽屉期间打开新抽屉，不复用旧抽屉的状态', (tester) async {
    final controller = MultiDrawerController();
    await tester.pumpWidget(_buildApp(controller));
    await tester.pumpAndSettle();

    controller.push(const _SnapshotDrawer(value: 'A'), () => true);
    await tester.pumpAndSettle();
    expect(find.text('snapshot:A'), findsOneWidget);

    // 关闭 A 走退场动画与延时移除，期间列表可点击并压入 B
    final popFuture = controller.popWithAnimation();
    await tester.pump(const Duration(milliseconds: 50));
    controller.push(const _SnapshotDrawer(value: 'B'), () => true);
    // 新抽屉入栈后遮罩保持显示并恢复拦截，不随旧抽屉的退场淡出
    await _pumpUntil(tester, () => controller.length == 1);
    await popFuture;
    await tester.pumpAndSettle();

    expect(find.text('snapshot:B'), findsOneWidget);
    expect(find.text('snapshot:A'), findsNothing);
    expect(_scrimProgress(tester), 1);
    expect(_scrimIgnored(tester), isFalse);

    // 遮罩仍可关闭新抽屉
    await tester.tapAt(const Offset(100, 300));
    await _pumpUntil(tester, () => controller.isEmpty);
  });

  testWidgets('最后一个抽屉移除后排空帧', (tester) async {
    final counter = FrameCounter(tester);
    final controller = MultiDrawerController();
    await tester.pumpWidget(_buildApp(controller));
    await tester.pumpAndSettle();
    controller.push(const _SnapshotDrawer(value: 'A'), () => true);
    await tester.pumpAndSettle();

    // popWithAnimation 在移除前即返回；退场动画播完后延时一个时长再移除
    unawaited(controller.popWithAnimation());
    await _pumpUntil(tester, () => controller.isEmpty);

    expect(await counter.flush(tester), greaterThanOrEqualTo(frameDrainCount - 1));
  });

  testWidgets('抽屉滑入与遮罩淡入默认取主题浮层动效时长', (tester) async {
    final controller = MultiDrawerController();
    await tester.pumpWidget(_buildApp(controller));
    await tester.pumpAndSettle();

    controller.push(const _SnapshotDrawer(value: 'A'), () => true);
    // 过渡进行到一半：遮罩与抽屉都还在途中
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 150));
    final scrim = _scrimProgress(tester);
    expect(scrim, isNotNull);
    expect(scrim!, inExclusiveRange(0, 1));
    final midDx = tester.getTopLeft(find.text('snapshot:A')).dx;

    // 再过 150ms 到达主题的 300ms：遮罩与抽屉同时到位
    await tester.pump(const Duration(milliseconds: 150));
    expect(_scrimProgress(tester), 1);
    expect(tester.getTopLeft(find.text('snapshot:A')).dx, lessThan(midDx));
  });

  testWidgets('宿主传入 duration 时滑入与遮罩淡入跟随该时长', (tester) async {
    final controller = MultiDrawerController();
    await tester.pumpWidget(_buildApp(controller, duration: const Duration(milliseconds: 100)));
    await tester.pumpAndSettle();

    controller.push(const _SnapshotDrawer(value: 'A'), () => true);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(_scrimProgress(tester), 1);
  });

  testWidgets('关闭最后一个抽屉时遮罩随面板淡出，退场期间不拦截点击', (tester) async {
    final controller = MultiDrawerController();
    await tester.pumpWidget(_buildApp(controller));
    await tester.pumpAndSettle();
    controller.push(const _SnapshotDrawer(value: 'A'), () => true);
    await tester.pumpAndSettle();

    await tester.tapAt(const Offset(100, 300));
    // 退场进行到一半：遮罩在淡出而不是瞬间消失，点击已可穿透
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 150));
    final scrim = _scrimProgress(tester);
    expect(scrim, isNotNull);
    expect(scrim!, inExclusiveRange(0, 1));
    expect(_scrimIgnored(tester), isTrue);

    // 再过 150ms 遮罩淡尽，抽屉滑出
    await tester.pump(const Duration(milliseconds: 150));
    expect(_scrimProgress(tester), 0);

    await _pumpUntil(tester, () => controller.isEmpty);
    expect(find.text('snapshot:A'), findsNothing);
  });

  testWidgets('遮罩淡出途中压入新抽屉，遮罩淡回并继续拦截点击', (tester) async {
    final controller = MultiDrawerController();
    await tester.pumpWidget(_buildApp(controller));
    await tester.pumpAndSettle();
    controller.push(const _SnapshotDrawer(value: 'A'), () => true);
    await tester.pumpAndSettle();

    // 遮罩淡出到一半时压入新抽屉
    unawaited(controller.popWithAnimation());
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));
    controller.push(const _SnapshotDrawer(value: 'B'), () => true);
    await tester.pumpAndSettle();

    expect(_scrimProgress(tester), 1);
    expect(_scrimIgnored(tester), isFalse);
    await _pumpUntil(tester, () => controller.length == 1);
    expect(find.text('snapshot:B'), findsOneWidget);
  });
}
