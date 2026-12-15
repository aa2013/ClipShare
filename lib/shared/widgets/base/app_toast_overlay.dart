import 'package:clipshare/shared/extensions/context_extension.dart';
import 'package:clipshare_ui/clipshare_ui.dart';
import 'package:material_ui/material_ui.dart';

/// 窗口级 toast 叠层：把 [CToastHost] 叠在窗口内容之上。
///
/// 大屏顶部、小屏底部，随窗口宽度切换。
class AppToastOverlay extends StatelessWidget {
  const AppToastOverlay({
    super.key,
    required this.controller,
    required this.child,
  });

  /// 当前窗口的 toast 控制器。
  final CToastController controller;

  /// 窗口内容。
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        child,
        SafeArea(
          child: CToastHost(
            controller: controller,
            alignment: context.isCompactScreen ? .bottomCenter : .topCenter,
          ),
        ),
      ],
    );
  }
}
