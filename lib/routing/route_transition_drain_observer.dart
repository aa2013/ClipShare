import 'package:clipshare_ui/clipshare_ui.dart';
import 'package:flutter/widgets.dart';

/// 路由过渡结束后排水，释放过渡期间分配的整页离屏渲染目标。
///
/// 弹出类路由（弹窗、底部面板）进场结束后排水可释放淡入图层留下的纹理，
/// 打开期间只保留背景模糊正在读取的纹理。无过渡时长的页面路由没有离屏开销，不处理。
class RouteTransitionDrainObserver extends NavigatorObserver {
  /// 每个 Navigator 须各自持有实例，观察者不能在多个 Navigator 间复用。
  RouteTransitionDrainObserver();

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) {
    _listen(route);
  }

  @override
  void didReplace({Route<dynamic>? newRoute, Route<dynamic>? oldRoute}) {
    if (newRoute != null) {
      _listen(newRoute);
    }
  }

  /// 监听路由动画状态，到位后排水。
  void _listen(Route<dynamic> route) {
    if (route is! TransitionRoute<dynamic>) {
      return;
    }
    final animation = route.animation;
    // 无过渡的页面路由不产生离屏开销；弹出类路由的面板自身仍可能带模糊。
    if (animation == null || (route.transitionDuration == .zero && route is! PopupRoute)) {
      return;
    }
    void onStatus(AnimationStatus status) {
      switch (status) {
        case .forward:
        case .reverse:
          return;
        case .completed:
          drainFrames();
        case .dismissed:
          animation.removeStatusListener(onStatus);
          drainFrames();
      }
    }

    animation.addStatusListener(onStatus);
  }
}
