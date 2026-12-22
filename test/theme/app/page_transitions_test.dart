import 'dart:async';

import 'package:clipshare/theme/app/app_theme.dart';
import 'package:clipshare_ui/clipshare_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  /// 读取当前页面包装层里的水平位移。
  double readTransitionDx(WidgetTester tester, String text) {
    final translate = tester.widget<Transform>(
      find.ancestor(of: find.text(text), matching: find.byType(Transform)).first,
    );
    return translate.transform.getTranslation().x;
  }

  test('主窗口明暗主题全平台统一使用 AppPageTransitionsBuilder', () {
    for (final theme in [lightThemeData, darkThemeData]) {
      for (final platform in TargetPlatform.values) {
        expect(theme.pageTransitionsTheme.builders[platform], isA<AppPageTransitionsBuilder>());
      }
    }
    const builder = AppPageTransitionsBuilder();
    expect(builder.transitionDuration, CMotion.standard.page);
    expect(builder.reverseTransitionDuration, CMotion.standard.page);
  });

  testWidgets('页面跳转：新页以整页宽度线性滑入，旧页保持不动，页面带不透明背景', (tester) async {
    final navigatorKey = GlobalKey<NavigatorState>();
    await tester.pumpWidget(
      MaterialApp(
        navigatorKey: navigatorKey,
        theme: lightThemeData,
        home: const Center(child: Text('first')),
      ),
    );
    final width = tester.getSize(find.byType(MaterialApp)).width;

    navigatorKey.currentState!.push(
      MaterialPageRoute<void>(builder: (_) => const Center(child: Text('second'))),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 175));

    // 线性曲线在过半时刻滑入一半屏宽；旧页不参与位移；过渡页自带 mesh 背景。
    expect(readTransitionDx(tester, 'second'), closeTo(width / 2, 1));
    expect(readTransitionDx(tester, 'first'), 0);
    expect(
      find.ancestor(of: find.text('second'), matching: find.byType(CMeshBackground)),
      findsOneWidget,
    );
    expect(
      find.ancestor(of: find.text('second'), matching: find.byType(CGlassMeshBackdrop)),
      findsOneWidget,
    );
    expect(
      find.ancestor(of: find.text('second'), matching: find.byType(Opacity)),
      findsNothing,
    );

    await tester.pumpAndSettle();
    expect(readTransitionDx(tester, 'second'), 0);
  });

  testWidgets('页面返回：当前页以整页宽度线性滑出，旧页保持不动', (tester) async {
    final navigatorKey = GlobalKey<NavigatorState>();
    await tester.pumpWidget(
      MaterialApp(
        navigatorKey: navigatorKey,
        theme: lightThemeData,
        home: const Center(child: Text('first')),
      ),
    );
    final width = tester.getSize(find.byType(MaterialApp)).width;

    navigatorKey.currentState!.push(
      MaterialPageRoute<void>(builder: (_) => const Center(child: Text('second'))),
    );
    await tester.pumpAndSettle();

    navigatorKey.currentState!.pop();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 175));

    // 返回方向同样线性推进：过半时刻已滑出半屏，底层页不位移。
    expect(readTransitionDx(tester, 'second'), closeTo(width / 2, 1));
    expect(readTransitionDx(tester, 'first'), 0);

    await tester.pumpAndSettle();
    expect(find.text('second'), findsNothing);
    expect(find.text('first'), findsOneWidget);
  });

  testWidgets('go_router 默认页面走 material_ui MaterialPage 并应用主题过渡', (tester) async {
    final router = GoRouter(
      initialLocation: '/a',
      routes: [
        GoRoute(path: '/a', builder: (_, _) => const Center(child: Text('route-a'))),
        GoRoute(path: '/b', builder: (_, _) => const Center(child: Text('route-b'))),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      MaterialApp.router(
        theme: lightThemeData,
        routerConfig: router,
      ),
    );
    await tester.pumpAndSettle();
    final width = tester.getSize(find.byType(MaterialApp)).width;

    unawaited(router.push('/b'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 175));

    final navigator = tester.state<NavigatorState>(find.byType(Navigator));
    expect(navigator.widget.pages.last, isA<MaterialPage<void>>());
    expect(readTransitionDx(tester, 'route-b'), closeTo(width / 2, 1));

    await tester.pumpAndSettle();
    expect(readTransitionDx(tester, 'route-b'), 0);
  });
}
