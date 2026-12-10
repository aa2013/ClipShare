import 'package:clipshare/features/device/widgets/rotating_sync_icon.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

Widget _wrap(Widget child) {
  return MaterialApp(home: Scaffold(body: Center(child: child)));
}

RotationTransition _findTransition(WidgetTester tester) {
  return tester.widget<RotationTransition>(
    find.descendant(
      of: find.byType(RotatingSyncIcon),
      matching: find.byType(RotationTransition),
    ),
  );
}

void main() {
  group('RotatingSyncIcon', () {
    testWidgets('旋转改用线性采样避免小图标抖动', (tester) async {
      await tester.pumpWidget(_wrap(const RotatingSyncIcon(size: 12)));

      expect(_findTransition(tester).filterQuality, FilterQuality.medium);
    });

    testWidgets('按固定周期持续旋转', (tester) async {
      await tester.pumpWidget(_wrap(const RotatingSyncIcon(size: 12)));

      final start = _findTransition(tester).turns.value;
      await tester.pump(RotatingSyncIcon.period ~/ 4);
      final quarter = _findTransition(tester).turns.value;
      expect(quarter, isNot(start));

      await tester.pump(RotatingSyncIcon.period ~/ 2);
      final threeQuarters = _findTransition(tester).turns.value;
      expect(threeQuarters, isNot(quarter));

      // 卸载以停止旋转 ticker。
      await tester.pumpWidget(const SizedBox.shrink());
    });
  });
}