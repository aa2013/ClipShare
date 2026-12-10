import 'package:clipshare/l10n/l10n.dart';
import 'package:clipshare_ui/clipshare_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

/// 紧凑顶栏统一返回按钮，默认退出当前路由。
class AppBarBackButton extends StatelessWidget {
  /// 自定义返回行为；为空时 pop 当前路由。
  final VoidCallback? onPressed;

  const AppBarBackButton({super.key, this.onPressed});

  @override
  Widget build(BuildContext context) {
    // 移动端使用完整箭头轮廓，尺寸与命中区域由组件平台规格提供。
    final touch = context.cControls.touch;
    return CIconButton(
      size: .sm,
      tooltip: l10n.back,
      onPressed: onPressed ?? () => context.pop(),
      icon: Icon(touch ? Icons.arrow_back_rounded : Icons.chevron_left),
    );
  }
}
