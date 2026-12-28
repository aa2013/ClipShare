import 'package:clipshare/shared/utils/in_app_drag_tracker.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('InAppDragTracker', () {
    test('登记后处于应用内拖拽，结束后复位', () {
      addTearDown(InAppDragTracker.end);
      expect(InAppDragTracker.isActive, isFalse);

      InAppDragTracker.begin();
      expect(InAppDragTracker.isActive, isTrue);

      InAppDragTracker.end();
      expect(InAppDragTracker.isActive, isFalse);
    });

    test('重复登记不叠加，单次结束即复位', () {
      addTearDown(InAppDragTracker.end);

      InAppDragTracker.begin();
      InAppDragTracker.begin();
      InAppDragTracker.end();
      expect(InAppDragTracker.isActive, isFalse);
    });
  });
}
