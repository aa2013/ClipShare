import 'dart:ui';

import 'package:material_ui/material_ui.dart';

/// 全局滚动行为：桌面端允许鼠标拖拽滚动，覆盖水平滚动视图。
///
/// 主窗口与弹窗窗口的 [MaterialApp] 统一配置该行为。
class AppScrollBehavior extends MaterialScrollBehavior {
  const AppScrollBehavior();

  @override
  Set<PointerDeviceKind> get dragDevices => {
    ...super.dragDevices,
    PointerDeviceKind.mouse,
  };
}
