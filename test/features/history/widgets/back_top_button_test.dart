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

  testWidgets('同路由多个按钮并存时压栈不触发 Hero tag 冲突', (tester) async {
    final controller = ScrollController();
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Column(
            children: [
              // 模拟首页壳内多个页面的回到顶部按钮常驻同一路由。
              BackTopButton(controller: controller),
              BackTopButton(controller: controller),
              Builder(
                builder: (context) => TextButton(
                  onPressed: () {
                    Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (context) => const Scaffold(
                          body: Text('next-page'),
                        ),
                      ),
                    );
                  },
                  child: const Text('push'),
                ),
              ),
            ],
          ),
        ),
      ),
    );

    await tester.tap(find.text('push'));
    await tester.pumpAndSettle();

    expect(find.text('next-page'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
