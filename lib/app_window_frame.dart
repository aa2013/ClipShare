import 'package:clipshare/app_title_layout.dart';
import 'package:clipshare/shared/widgets/base/app_toast_overlay.dart';
import 'package:clipshare_ui/clipshare_ui.dart';
import 'package:material_ui/material_ui.dart';

/// 窗口内容框架：自绘标题栏 + 内容区 + 窗口级 toast 叠层。
class AppWindowFrame extends StatelessWidget {
  const AppWindowFrame({
    super.key,
    required this.title,
    required this.toastController,
    required this.child,
  });

  /// 窗口标题。
  final String title;

  /// 当前窗口的 toast 控制器，由窗口外壳创建并托管。
  final CToastController toastController;

  /// 窗口内容（主窗口为导航器，弹窗窗口为路由导航器）。
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return AppTitleBarLayout(
      title: AppTitle(title: title),
      child: AppToastOverlay(
        controller: toastController,
        child: child,
      ),
    );
  }
}
