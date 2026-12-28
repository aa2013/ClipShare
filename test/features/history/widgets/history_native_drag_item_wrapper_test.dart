import 'package:clipshare/core/platform/desktop/window/window_provider.dart';
import 'package:clipshare/features/history/widgets/card/history_native_drag_item_wrapper.dart';
import 'package:clipshare/shared/utils/in_app_drag_tracker.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nativeapi_flutter/nativeapi_flutter.dart';

import '../../../helpers/history_notifier_fakes.dart';

void main() {
  testWidgets('拖拽开始与结束时登记应用内拖拽状态', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [mainWindowProvider.overrideWithValue(Window.borrowed(0))],
        child: Directionality(
          textDirection: TextDirection.ltr,
          child: HistoryNativeDragItemWrapper(
            history: testHistory(),
            child: const SizedBox(width: 100, height: 50),
          ),
        ),
      ),
    );
    final area = tester.widget<DragOutArea>(find.byType(DragOutArea));
    expect(area.text, testHistory().content);

    addTearDown(InAppDragTracker.end);
    area.onDragStarted!();
    expect(InAppDragTracker.isActive, isTrue);

    area.onDragEnded!(DragOperation.copy);
    expect(InAppDragTracker.isActive, isFalse);
  });
}
