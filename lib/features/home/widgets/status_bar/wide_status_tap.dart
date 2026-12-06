import 'package:flutter/material.dart';

/// 把子组件包装为可点击区域，悬停显示手型光标；未提供回调时原样返回。
class WideStatusTap extends StatelessWidget {
  const WideStatusTap({super.key, required this.child, this.onTap});

  final Widget child;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    if (onTap == null) {
      return child;
    }
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: child,
      ),
    );
  }
}
