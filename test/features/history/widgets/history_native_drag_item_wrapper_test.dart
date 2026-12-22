import 'package:clipshare/features/history/widgets/card/history_native_drag_item_wrapper.dart';
import 'package:clipshare/shared/utils/in_app_drag_tracker.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:super_drag_and_drop/super_drag_and_drop.dart';

import '../../../helpers/fake_drag_session.dart';
import '../../../helpers/history_notifier_fakes.dart';

void main() {
  testWidgets('拖拽配置生成时登记应用内拖拽会话', (tester) async {
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: HistoryNativeDragItemWrapper(
          history: testHistory(),
          child: const SizedBox(width: 100, height: 50),
        ),
      ),
    );
    final draggable = tester.widget<DraggableWidget>(find.byType(DraggableWidget));
    final session = FakeDragSession();
    addTearDown(session.dispose);
    final configuration = DragConfiguration(
      items: const [],
      allowedOperations: const [DropOperation.copy],
    );

    final result = draggable.onDragConfiguration!(configuration, session);
    expect(InAppDragTracker.isActive, isTrue);
    expect(result, same(configuration));

    session.complete(DropOperation.copy);
    expect(InAppDragTracker.isActive, isFalse);
  });
}
