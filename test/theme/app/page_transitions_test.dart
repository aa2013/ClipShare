import 'dart:async';

import 'package:clipshare/theme/app/app_theme.dart';
import 'package:clipshare_ui/clipshare_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  /// 读取当前页面包装层里的水平位移与不透明度。
  ({double dx, double opacity}) readTransition(WidgetTester tester, String text) {
    final translate = tester.widget<Transform>(
      find.ancestor(of: find.text(text), matching: find.byType(Transform)).first,
    );
    final opacity = tester.widget<Opacity>(
      find.ancestor(of: find.text(text), matching: find.byType(Opacity)).first,
    );
    return (dx: translate.transform.getTranslation().x, opacity: opacity.opacity);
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

  testWidgets('页面跳转：新页自右侧滑入并淡入，动画结束后归位', (tester) async {
    final navigatorKey = GlobalKey<NavigatorState>();
    await tester.pumpWidget(
      MaterialApp(
        navigatorKey: navigatorKey,
        theme: lightThemeData,
        home: const Center(child: Text('first')),
      ),
    );

    navigatorKey.currentState!.push(
      MaterialPageRoute<void>(builder: (_) => const Center(child: Text('second'))),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 175));

    final mid = readTransition(tester, 'second');
    expect(mid.dx, greaterThan(0));
    expect(mid.dx, lessThan(40));
    expect(mid.opacity, lessThan(1));
    expect(mid.opacity, greaterThan(0));

    await tester.pumpAndSettle();
    final settled = readTransition(tester, 'second');
    expect(settled.dx, 0);
    expect(settled.opacity, 1);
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

    unawaited(router.push('/b'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 175));

    final navigator = tester.state<NavigatorState>(find.byType(Navigator));
    expect(navigator.widget.pages.last, isA<MaterialPage<void>>());
    final mid = readTransition(tester, 'route-b');
    expect(mid.dx, greaterThan(0));
    expect(mid.opacity, lessThan(1));

    await tester.pumpAndSettle();
    final settled = readTransition(tester, 'route-b');
    expect(settled.dx, 0);
    expect(settled.opacity, 1);
  });
}
