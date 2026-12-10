import 'package:clipshare_ui/clipshare_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:qr_flutter/qr_flutter.dart';

/// 二维码弹窗宽度，保持与 Material 弹窗默认最小宽度一致。
const _dialogMaxWidth = 280.0;

class QrImageDialog extends StatelessWidget {
  final String title;
  final String data;
  final double width;

  const QrImageDialog({
    super.key,
    required this.title,
    required this.data,
    this.width = 200,
  });

  @override
  Widget build(BuildContext context) {
    return CDialogPanel(
      title: title,
      maxWidth: _dialogMaxWidth,
      body: Center(
        child: SizedBox(
          width: width,
          height: width,
          child: QrImageView(
            data: data,
            eyeStyle: const QrEyeStyle(
              eyeShape: QrEyeShape.square,
              color: Colors.blueGrey,
            ),
            dataModuleStyle: const QrDataModuleStyle(color: Colors.blueGrey),
          ),
        ),
      ),
    );
  }
}
