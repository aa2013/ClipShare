import 'package:clipshare/shared/utils/in_app_drag_tracker.dart';
import 'package:clipshare/shared/widgets/external_drop_region.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nativeapi_flutter/nativeapi_flutter.dart';
import 'package:super_drag_and_drop/super_drag_and_drop.dart' show DropOperation;

import '../../helpers/fake_drag_session.dart';

void main() {
  /// 构建外部拖入区，返回内部的 DropRegion 以便直接触发其回调。
  Future<DropRegion> pumpRegion(
    WidgetTester tester, {
    required List<bool> activeChanges,
    required List<List<String>> droppedPaths,
  }) async {
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: ExternalDropRegion(
          window: Window.borrowed(0),
          onDragActiveChanged: activeChanges.add,
          onDropped: droppedPaths.add,
          child: const SizedBox.expand(),
        ),
      ),
    );
    return tester.widget<DropRegion>(find.byType(DropRegion));
  }

  testWidgets('外部拖入正常切换悬停态并交付投放文件', (tester) async {
    final activeChanges = <bool>[];
    final droppedPaths = <List<String>>[];
    final region = await pumpRegion(
      tester,
      activeChanges: activeChanges,
      droppedPaths: droppedPaths,
    );

    region.onDragEntered?.call(Offset.zero);
    region.onDragExited?.call();
    region.onDropped!(
      const DropRegionDropDetails(
        localPosition: Offset.zero,
        filePaths: ['/tmp/a.txt'],
        text: null,
      ),
    );

    expect(activeChanges, [true, false]);
    expect(droppedPaths, [
      ['/tmp/a.txt'],
    ]);
  });

  testWidgets('应用内拖拽进入时不展示遮罩且投放被忽略', (tester) async {
    final activeChanges = <bool>[];
    final droppedPaths = <List<String>>[];
    final region = await pumpRegion(
      tester,
      activeChanges: activeChanges,
      droppedPaths: droppedPaths,
    );
    final session = FakeDragSession();
    addTearDown(session.dispose);
    InAppDragTracker.begin(session);

    region.onDragEntered?.call(Offset.zero);
    region.onDropped!(
      const DropRegionDropDetails(
        localPosition: Offset.zero,
        filePaths: ['/tmp/history.txt'],
        text: null,
      ),
    );
    expect(activeChanges, [false, false]);
    expect(droppedPaths, isEmpty);

    session.complete(DropOperation.copy);
    expect(InAppDragTracker.isActive, isFalse);
  });
}
