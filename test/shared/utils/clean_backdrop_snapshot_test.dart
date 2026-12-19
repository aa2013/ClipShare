import 'dart:ui' as ui;

import 'package:clipshare/shared/utils/dialog.dart';
import 'package:clipshare/shared/widgets/base/multi_drawer.dart';
import 'package:clipshare_ui/clipshare_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

/// 统计背景快照中的非白像素数量，用于断言菜单等浮层未被烘焙进快照。
Future<int> _countNonWhitePixels(
  WidgetTester tester,
  CBackdropSnapshot snapshot,
) async {
  final bytes = await tester.runAsync(
    () => snapshot.image.toByteData(format: ui.ImageByteFormat.rawRgba),
  );
  expect(bytes, isNotNull);
  final data = bytes!.buffer.asUint8List();
  final width = snapshot.image.width;
  final height = snapshot.image.height;
  // 跳过图像边缘的模糊采样过渡像素，只检查内部区域是否残留浮层内容。
  const border = 3;
  var count = 0;
  for (var y = border; y < height - border; y++) {
    for (var x = border; x < width - border; x++) {
      final i = (y * width + x) * 4;
      if (data[i] < 240 || data[i + 1] < 240 || data[i + 2] < 240) {
        count++;
      }
    }
  }
  return count;
}

/// 搭建带背景快照边界与纯白背景的测试宿主，返回宿主 context。
Future<BuildContext> _pumpWhiteHost(
  WidgetTester tester,
  Widget Function(BuildContext context) homeBuilder,
) async {
  late BuildContext hostContext;
  await tester.pumpWidget(
    MaterialApp(
      theme: CTheme.light(material: const CMaterialConfig(useBlur: false)),
      builder: (context, child) => CBackdropSnapshotBoundary(
        child: child ?? const SizedBox.shrink(),
      ),
      home: Builder(
        builder: (context) {
          hostContext = context;
          return homeBuilder(context);
        },
      ),
    ),
  );
  await tester.pump();
  return hostContext;
}

void main() {
  testWidgets('从右键菜单打开弹窗时先移除菜单并等待干净帧再捕获快照', (tester) async {
    final hostContext = await _pumpWhiteHost(
      tester,
      (_) => const ColoredBox(
        color: Color(0xFFFFFFFF),
        child: SizedBox.expand(),
      ),
    );
    await CContextMenuPanel.show(
      hostContext,
      globalPosition: const Offset(100, 100),
      entries: [
        CMenuEntry.item(
          label: 'Open dialog',
          onTap: () {
            dialogManager.open(
              hostContext,
              const SizedBox(
                width: 120,
                height: 80,
                child: Center(child: Text('dialog-body')),
              ),
            );
          },
        ),
      ],
    );
    await tester.pumpAndSettle();
    expect(find.byType(CContextMenuPanel), findsOneWidget);

    await tester.tap(find.text('Open dialog'));
    await tester.pumpAndSettle();

    expect(find.byType(CContextMenuPanel), findsNothing);
    expect(find.text('dialog-body'), findsOneWidget);
    final snapshot = tester.widget<CBackdropSnapshot>(find.byType(CBackdropSnapshot));
    expect(await _countNonWhitePixels(tester, snapshot), 0);

    await dialogManager.closeAll();
    await tester.pumpAndSettle();
  });

  testWidgets('从右键菜单打开抽屉时先移除菜单并等待干净帧再捕获遮罩快照', (tester) async {
    final controller = MultiDrawerController();
    final hostContext = await _pumpWhiteHost(
      tester,
      (_) => Stack(
        children: [
          const Positioned.fill(
            child: ColoredBox(
              color: Color(0xFFFFFFFF),
              child: SizedBox.expand(),
            ),
          ),
          MultiDrawer(controller: controller, width: 300),
        ],
      ),
    );
    await CContextMenuPanel.show(
      hostContext,
      globalPosition: const Offset(100, 100),
      entries: [
        CMenuEntry.item(
          label: 'Open drawer',
          onTap: () => controller.push(const Text('drawer-body'), () => true),
        ),
      ],
    );
    await tester.pumpAndSettle();
    expect(find.byType(CContextMenuPanel), findsOneWidget);

    await tester.tap(find.text('Open drawer'));
    await tester.pumpAndSettle();

    expect(find.byType(CContextMenuPanel), findsNothing);
    expect(find.text('drawer-body'), findsOneWidget);
    final snapshot = tester.widget<CBackdropSnapshot>(find.byType(CBackdropSnapshot));
    expect(await _countNonWhitePixels(tester, snapshot), 0);

    controller.closeAll();
    await tester.pumpAndSettle();
  });
}
