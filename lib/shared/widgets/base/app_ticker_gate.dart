import 'package:material_ui/material_ui.dart';

/// 应用级 Ticker 开关：窗口隐藏或最小化时关闭整棵子树的 Ticker。
///
/// 页面级 [TickerMode] 只表达应用内页面/路由是否在前台，窗口隐藏、最小化到托盘时不会变化。
/// 只用于主窗口内容子树：TickerMode 的继承不受 LookupBoundary 隔离，
/// 包住弹窗宿主会连带关掉独立窗口里的动画。
/// 可见性同时取两个来源：
/// * [windowVisible]：桌面端由原生窗口事件维护；
/// * 应用生命周期：进入 hidden 及之后的状态关闭，覆盖移动端退到后台。
class AppTickerGate extends StatefulWidget {
  /// 主窗口是否已显示且未最小化；移动端恒为 true。
  final bool windowVisible;

  final Widget child;

  const AppTickerGate({
    super.key,
    required this.child,
    this.windowVisible = true,
  });

  @override
  State<AppTickerGate> createState() => _AppTickerGateState();
}

class _AppTickerGateState extends State<AppTickerGate> {
  late final AppLifecycleListener _lifecycleListener;
  late bool _lifecycleEnabled;

  @override
  void initState() {
    super.initState();
    _lifecycleEnabled = _isLifecycleTickerEnabled(WidgetsBinding.instance.lifecycleState);
    _lifecycleListener = AppLifecycleListener(onStateChange: _onStateChange);
  }

  /// 仅应用不可见的生命周期状态关闭 Ticker；inactive 表示窗口仍可见但失焦，需保持开启。
  static bool _isLifecycleTickerEnabled(AppLifecycleState? state) {
    switch (state) {
      case null:
      case AppLifecycleState.resumed:
      case AppLifecycleState.inactive:
        return true;
      case AppLifecycleState.hidden:
      case AppLifecycleState.paused:
      case AppLifecycleState.detached:
        return false;
    }
  }

  void _onStateChange(AppLifecycleState state) {
    final enabled = _isLifecycleTickerEnabled(state);
    if (enabled == _lifecycleEnabled) {
      return;
    }
    setState(() => _lifecycleEnabled = enabled);
  }

  @override
  void dispose() {
    _lifecycleListener.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return TickerMode(
      enabled: widget.windowVisible && _lifecycleEnabled,
      child: widget.child,
    );
  }
}
