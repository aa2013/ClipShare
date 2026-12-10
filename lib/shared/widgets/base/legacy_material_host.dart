// 旧 material 仅用于给仍依赖它的三方组件提供 legacy 祖先，禁止在其他业务代码中引用。
// ignore: deprecated_member_use
import 'package:flutter/material.dart' as legacy;
import 'package:material_ui/material_ui.dart';

/// 为仍依赖旧 material 的三方组件补齐 legacy 组件树祖先。
///
/// 兼容桥只转接 Theme 与 MaterialLocalizations；旧 material 组件还会校验
/// legacy Material 祖先，因此这里用透明 Material 补齐，不额外绘制底色。
class LegacyMaterialHost extends StatelessWidget {
  const LegacyMaterialHost({super.key, required this.child});

  /// 需要访问 legacy material 祖先的子树。
  final Widget child;

  @override
  Widget build(BuildContext context) {
    // ignore: deprecated_member_use
    return MaterialUiCompatibilityBridge(
      child: legacy.Material(
        type: legacy.MaterialType.transparency,
        child: child,
      ),
    );
  }
}
