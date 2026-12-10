import 'package:material_ui/material_ui.dart';

/// 可重排列表的透明拖拽代理。
///
/// 默认代理用不透明 Material 绘制拖动中的条目，会垫出主题底色（浅色主题下为白色）；
/// 透明代理保留 Material 祖先供 InkWell 等后代使用，同时不引入底色。
Widget transparentReorderableProxy(
  Widget child,
  int index,
  Animation<double> animation,
) {
  return Material(
    type: MaterialType.transparency,
    child: child,
  );
}
