import 'package:clipshare_ui/clipshare_ui.dart';
import 'package:material_ui/material_ui.dart';

/// 全局 toast 控制器，作为未包裹 [ToastScope] 时的兜底宿主。
final toastController = CToastController();

/// 窗口级 toast 作用域：为当前窗口内的 toast 调用提供独立控制器。
class ToastScope extends InheritedWidget {
  const ToastScope({
    super.key,
    required this.controller,
    required super.child,
  });

  /// 当前窗口的 toast 控制器。
  final CToastController controller;

  /// 查找最近的 [ToastScope]；用于回调等非构建期场景，不建立依赖关系。
  static ToastScope? maybeOf(BuildContext context) {
    return context.getInheritedWidgetOfExactType<ToastScope>();
  }

  @override
  bool updateShouldNotify(ToastScope oldWidget) {
    return !identical(controller, oldWidget.controller);
  }
}

/// 解析 [context] 所在窗口的 toast 控制器；未包裹 [ToastScope] 时回退到全局控制器。
CToastController toastControllerOf(BuildContext context) {
  return ToastScope.maybeOf(context)?.controller ?? toastController;
}

/// toast 统一入口。
class ToastManager {
  const ToastManager(this._controller);

  static const Duration _duration = Duration(seconds: 4);

  /// 未找到窗口级 [ToastScope] 时使用的兜底控制器。
  final CToastController _controller;

  void info(BuildContext context, String text) {
    _show(context, text, .info);
  }

  void success(BuildContext context, String text) {
    _show(context, text, .ok);
  }

  void warn(BuildContext context, String text) {
    _show(context, text, .warn);
  }

  void error(BuildContext context, String text) {
    _show(context, text, .err);
  }

  void _show(BuildContext context, String text, CToastType type) {
    final controller = ToastScope.maybeOf(context)?.controller ?? _controller;
    controller.show(text, type: type, duration: _duration);
  }
}

final toast = ToastManager(toastController);
