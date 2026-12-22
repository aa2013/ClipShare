import 'package:flutter/widgets.dart';

/// 设置弹窗内二级页的控制接口：打开二级页与返回上一级。
class SubPageController {
  final ValueChanged<Widget> open;
  final VoidCallback pop;

  const SubPageController({
    required this.open,
    required this.pop,
  });
}

/// 二级页作用域：把设置弹窗的二级页能力暴露给内部页面。
///
/// 仅宽屏设置弹窗（`SettingsTabletPage`）提供；小屏整页与其它路由下为 null。
class SubPageScope extends InheritedWidget {
  final SubPageController controller;

  const SubPageScope({
    super.key,
    required this.controller,
    required super.child,
  });

  static SubPageScope? maybeOf(BuildContext context) {
    return context.dependOnInheritedWidgetOfExactType<SubPageScope>();
  }

  @override
  bool updateShouldNotify(SubPageScope oldWidget) {
    return controller != oldWidget.controller;
  }
}
