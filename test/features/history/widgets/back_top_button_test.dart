import 'package:clipshare/features/history/widgets/back_top_button.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('滚动越过阈值显示按钮，点击滚到顶后回调', (tester) async {
    final controller = ScrollController();
    addTearDown(controller.dispose);
    var backToTopCalls = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ListView.builder(
            controller: controller,
            itemCount: 100,
            itemBuilder: (context, index) => SizedBox(
              height: 100,
              child: Text('item-$index'),
            ),
          ),
          floatingActionButton: BackTopButton(
            controller: controller,
            onBackToTop: () async => backToTopCalls++,
          ),
        ),
      ),
    );

    AnimatedOpacity opacity() => tester.widget<AnimatedOpacity>(
      find.descendant(
        of: find.byType(BackTopButton),
        matching: find.byType(AnimatedOpacity),
      ),
    );

    expect(opacity().opacity, 0);

    controller.jumpTo(320);
    await tester.pump();
    expect(opacity().opacity, 1);

    await tester.tap(find.byType(FloatingActionButton));
    await tester.pumpAndSettle();
    expect(controller.offset, 0);
    expect(backToTopCalls, 1);
    // 回到顶部后按钮随滚动位置隐藏
    expect(opacity().opacity, 0);
  });
}
