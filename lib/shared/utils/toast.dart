import 'package:clipshare_ui/clipshare_ui.dart';
import 'package:material_ui/material_ui.dart';

/// 全局 toast 控制器，由根布局中的 CToastHost 承载。
final toastController = CToastController();

/// toast 统一入口。
class ToastManager {
  const ToastManager(this._controller);

  static const Duration _duration = Duration(seconds: 4);

  final CToastController _controller;

  void info(BuildContext context, String text) {
    _show(text, CToastType.info);
  }

  void success(BuildContext context, String text) {
    _show(text, CToastType.ok);
  }

  void warn(BuildContext context, String text) {
    _show(text, CToastType.warn);
  }

  void error(BuildContext context, String text) {
    _show(text, CToastType.err);
  }

  void _show(String text, CToastType type) {
    _controller.show(text, type: type, duration: _duration);
  }
}

final toast = ToastManager(toastController);
