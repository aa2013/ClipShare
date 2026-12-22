import 'package:clipshare/shared/utils/in_app_drag_tracker.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:super_drag_and_drop/super_drag_and_drop.dart';

import '../../helpers/fake_drag_session.dart';

void main() {
  group('InAppDragTracker', () {
    test('登记后处于应用内拖拽，会话完成后复位', () {
      final session = FakeDragSession();
      addTearDown(session.dispose);
      expect(InAppDragTracker.isActive, isFalse);

      InAppDragTracker.begin(session);
      expect(InAppDragTracker.isActive, isTrue);

      session.complete(DropOperation.copy);
      expect(InAppDragTracker.isActive, isFalse);
    });

    test('取消（userCancelled）同样复位', () {
      final session = FakeDragSession();
      addTearDown(session.dispose);

      InAppDragTracker.begin(session);
      session.complete(DropOperation.userCancelled);
      expect(InAppDragTracker.isActive, isFalse);
    });

    test('重复登记不叠加，单次完成即复位', () {
      final session = FakeDragSession();
      addTearDown(session.dispose);

      InAppDragTracker.begin(session);
      InAppDragTracker.begin(session);
      session.complete(DropOperation.copy);
      expect(InAppDragTracker.isActive, isFalse);
    });

    test('多会话独立，全部结束后才复位', () {
      final a = FakeDragSession();
      final b = FakeDragSession();
      addTearDown(a.dispose);
      addTearDown(b.dispose);

      InAppDragTracker.begin(a);
      InAppDragTracker.begin(b);
      a.complete(DropOperation.copy);
      expect(InAppDragTracker.isActive, isTrue);
      b.complete(DropOperation.move);
      expect(InAppDragTracker.isActive, isFalse);
    });

    test('登记已结束的会话不残留状态', () {
      final session = FakeDragSession();
      addTearDown(session.dispose);
      session.complete(DropOperation.copy);

      InAppDragTracker.begin(session);
      expect(InAppDragTracker.isActive, isFalse);
    });
  });
}
