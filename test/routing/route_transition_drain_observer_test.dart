import 'dart:async';

import 'package:clipshare/routing/route_transition_drain_observer.dart';
import 'package:clipshare_ui/clipshare_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/frame_counter.dart';

/// 页面过渡时长。
const _pageTransition = Duration(milliseconds: 300);

/// 搭建带排水观察者的应用。
Widget _buildApp() {
  return MaterialApp(
    navigatorObservers: [RouteTransitionDrainObserver()],
    home: const Scaffold(body: Center(child: Text('home'))),
  );
}

/// 带淡入淡出过渡的页面路由。
PageRouteBuilder<void> _pageRoute({Duration duration = _pageTransition}) {
  return PageRouteBuilder<void>(
    transitionDuration: duration,
    reverseTransitionDuration: duration,
    pageBuilder: (context, animation, secondaryAnimation) {
      return const Scaffold(body: Center(child: Text('page')));
    },
    transitionsBuilder: (context, animation, secondaryAnimation, child) {
      return FadeTransition(opacity: animation, child: child);
    },
  );
}

/// 逐帧推进直到路由动画到位（完成或复位）。
Future<void> _pumpUntilAnimationDone(WidgetTester tester, Animation<double> animation) async {
  while (!animation.isCompleted && !animation.isDismissed) {
    await tester.pump(const Duration(milliseconds: 50));
  }
}

void main() {
  testWidgets('页面路由进入过渡结束后排空帧', (tester) async {
    final counter = FrameCounter(tester);
    await tester.pumpWidget(_buildApp());
    await tester.pumpAndSettle();
    final navigator = tester.state<NavigatorState>(find.byType(Navigator));

    final route = _pageRoute();
    unawaited(navigator.push(route));
    await _pumpUntilAnimationDone(tester, route.animation!);

    // 动画到位的那一帧已消耗一帧排水；Navigator 自身在过渡收尾还会另排几帧
    expect(await counter.flush(tester), greaterThanOrEqualTo(frameDrainCount - 1));
  });

  testWidgets('页面路由退场后同样排空帧', (tester) async {
    final counter = FrameCounter(tester);
    await tester.pumpWidget(_buildApp());
    await tester.pumpAndSettle();
    final navigator = tester.state<NavigatorState>(find.byType(Navigator));
    final route = _pageRoute();
    unawaited(navigator.push(route));
    await tester.pumpAndSettle();

    navigator.pop();
    await _pumpUntilAnimationDone(tester, route.animation!);

    expect(await counter.flush(tester), greaterThanOrEqualTo(frameDrainCount - 1));
  });

  testWidgets('弹出类路由进场与退场结束后都排空帧', (tester) async {
    final counter = FrameCounter(tester);
    await tester.pumpWidget(_buildApp());
    await tester.pumpAndSettle();
    final context = tester.element(find.text('home'));

    unawaited(
      showGeneralDialog<void>(
        context: context,
        pageBuilder: (context, animation, secondaryAnimation) {
          return const Center(child: Text('dialog'));
        },
      ),
    );
    await tester.pump();
    final route = ModalRoute.of(tester.element(find.text('dialog')))!;
    await _pumpUntilAnimationDone(tester, route.animation!);
    // 进场淡入图层留下的整页纹理随排水释放，打开期间只保留背景模糊正在读取的纹理
    expect(await counter.flush(tester), greaterThanOrEqualTo(frameDrainCount - 1));

    Navigator.of(context).pop();
    await _pumpUntilAnimationDone(tester, route.animation!);

    expect(await counter.flush(tester), greaterThanOrEqualTo(frameDrainCount - 1));
  });

  testWidgets('无过渡时长的页面路由不排空帧', (tester) async {
    final counter = FrameCounter(tester);
    await tester.pumpWidget(_buildApp());
    await tester.pumpAndSettle();
    final navigator = tester.state<NavigatorState>(find.byType(Navigator));

    unawaited(navigator.push(_pageRoute(duration: Duration.zero)));
    await tester.pump();

    expect(await counter.flush(tester), lessThan(frameDrainCount - 1));
  });
}
