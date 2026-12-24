import 'dart:async';
import 'dart:convert';

import 'package:clipshare/l10n/l10n.dart';
import 'package:clipshare/shared/extensions/context_extension.dart';
import 'package:clipshare/shared/models/dialog_actions.dart';
import 'package:clipshare/shared/utils/dialog.dart';
import 'package:clipshare/shared/utils/log.dart';
import 'package:clipshare/shared/utils/toast.dart';
import 'package:clipshare/shared/widgets/app_bar_back_button.dart';
import 'package:clipshare_ui/clipshare_ui.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:qr_code_scanner_plus/qr_code_scanner_plus.dart';

class QRCodeScannerPage extends StatefulWidget {
  const QRCodeScannerPage({super.key});

  @override
  State<StatefulWidget> createState() => _QRCodeScannerPageState();
}

class _QRCodeScannerPageState extends State<QRCodeScannerPage> {
  static const logTag = 'QRCodeScannerController';
  Barcode? result;
  QRViewController? qrController;
  StreamSubscription<Barcode>? _scanSub;
  final GlobalKey qrKey = GlobalKey(debugLabel: 'QR');
  var flashStatus = 'off';
  var cameraFacing = 'back';

  @override
  Widget build(BuildContext context) {
    // For this example we check how width or tall the device is and change the scanArea and overlay accordingly.
    var scanArea = (context.screenWidth < 400 || context.screenHeight < 400) ? 150.0 : 300.0;
    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: CAppBar(
        leading: const AppBarBackButton(),
        icon: const Icon(Icons.qr_code_scanner_rounded),
        title: l10n.qrCodeScannerPageTitle,
      ),
      body: SafeArea(
        child: QRView(
          key: qrKey,
          onQRViewCreated: onQRViewCreated,
          overlay: QrScannerOverlayShape(
            borderColor: Colors.red,
            borderRadius: 10,
            borderLength: 30,
            borderWidth: 10,
            cutOutSize: scanArea,
          ),
          onPermissionSet: (ctrl, p) => onPermissionSet(context, p),
        ),
      ),
    );
  }

  void onQRViewCreated(QRViewController controller) {
    qrController = controller;
    _scanSub = controller.scannedDataStream.listen((scanData) {
      result = scanData;
      pauseCamera();
      try {
        HapticFeedback.mediumImpact();
        final json = jsonDecode(scanData.code!);
        logger.debug(logTag, scanData.code);
        if (mounted) {
          context.pop(json);
        }
      } catch (err, stack) {
        logger.warn(logTag, '$err $stack');
        if (mounted) {
          dialogManager.tips(
            context,
            autoDismiss: false,
            text: '${l10n.qrCodeScanError}: $err',
            actions: DialogActions(
              confirm: DialogAction(
                onPressed: () {
                  resumeCamera();
                  context.pop();
                },
              ),
            ),
          );
        }
      }
    });
    updateCameraInfo();
  }

  @override
  void dispose() {
    // QRView 卸载时自动释放相机控制器，页面销毁时取消扫描订阅
    final scanSub = _scanSub;
    if (scanSub != null) {
      unawaited(scanSub.cancel());
      _scanSub = null;
    }
    super.dispose();
  }

  void updateCameraInfo() async {
    final info = await qrController?.getCameraInfo();
    if (info != null) cameraFacing = info.name;
  }

  void toggleFlash() async {
    await qrController?.toggleFlash();
    flashStatus = (await qrController?.getFlashStatus())?.toString() ?? 'off';
  }

  void flipCamera() async {
    await qrController?.flipCamera();
    updateCameraInfo();
  }

  void pauseCamera() => qrController?.pauseCamera();

  void resumeCamera() => qrController?.resumeCamera();

  void onPermissionSet(BuildContext context, bool hasPermission) {
    if (!hasPermission) {
      toast.warn(context, 'no Permission');
    }
  }
}
