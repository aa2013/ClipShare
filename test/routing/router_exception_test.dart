import 'package:clipshare/routing/app_routes.dart';
import 'package:clipshare/routing/router.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

/// 外部 intent 可能把 content:// 之类的非路由地址推入平台导航通道，
/// 这里用真实 onException 处理器验证不会把整页导航栈替换为错误页。
const _unmatchedLocation = 'content://com.tencent.mm.external.fileprovider/external/guide.md';

/// 构造仅含启动页与首页的最小路由表，复用生产 onException 处理器。
GoRouter _buildRouter({String? initialLocation}) {
  return GoRouter(
    initialLocation: initialLocation ?? AppRoutes.splash.path,
    onException: onUnmatchedLocation,
    routes: [
      GoRoute(
        path: AppRoutes.splash.path,
        builder: (context, state) => const Text('splash'),
      ),
      GoRoute(
        path: AppRoutes.home.path,
        builder: (context, state) => const Text('home'),
      ),
    ],
  );
}

void main() {
  testWidgets('无法匹配的 location 保持当前页不变', (tester) async {
    final router = _buildRouter();
    addTearDown(router.dispose);

    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    await tester.pumpAndSettle();
    expect(find.text('splash'), findsOneWidget);

    router.go(AppRoutes.home.path);
    await tester.pumpAndSettle();
    expect(find.text('home'), findsOneWidget);

    router.go(_unmatchedLocation);
    await tester.pumpAndSettle();

    expect(find.text('home'), findsOneWidget);
    expect(find.text('Page Not Found'), findsNothing);
  });

  testWidgets('冷启动即收到无法匹配的 location 时回退启动页', (tester) async {
    final router = _buildRouter(initialLocation: _unmatchedLocation);
    addTearDown(router.dispose);

    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    await tester.pumpAndSettle();

    expect(find.text('splash'), findsOneWidget);
    expect(find.text('Page Not Found'), findsNothing);
  });
}
