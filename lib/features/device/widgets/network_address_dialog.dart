import 'dart:convert';
import 'dart:io';

import 'package:clipshare/core/services/device/local_device_info_provider.dart';
import 'package:clipshare/features/history/widgets/copy_icon_button.dart';
import 'package:clipshare/l10n/l10n.dart';
import 'package:clipshare/shared/extensions/context_extension.dart';
import 'package:clipshare/shared/utils/dialog.dart';
import 'package:clipshare/shared/utils/network_util.dart';
import 'package:clipshare/shared/widgets/base/empty_content.dart';
import 'package:clipshare_clipboard_listener/clipboard_manager.dart';
import 'package:clipshare_clipboard_listener/enums.dart';
import 'package:clipshare_ui/clipshare_ui.dart';
import 'package:flutter/material.dart';
import 'package:flutter_material_design_icons/flutter_material_design_icons.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../models/qr_device_connection_info.dart';

/// 弹窗宽度；左右布局下二维码与信息列表并排展示。
const _dialogWidth = 560.0;

/// 二维码边长。
const _qrSize = 200.0;

/// 右侧信息列表最大高度，超出后独立滚动。
const _infoListMaxHeight = 360.0;

/// 小屏弹窗高度占屏幕比例。
const _compactHeightRatio = 0.8;

/// 提取含 IPv4 地址的网卡信息，二维码与信息列表共用同一份数据。
List<DeviceInterfaceInfo> resolveDeviceInterfaceInfos(List<NetworkInterface> interfaces) {
  final result = <DeviceInterfaceInfo>[];
  for (final interfaceItem in interfaces) {
    final addresses = interfaceItem.addresses
        .where((address) => address.type == InternetAddressType.IPv4)
        .map((address) => address.address)
        .toList(growable: false);
    if (addresses.isEmpty) {
      continue;
    }
    result.add(
      DeviceInterfaceInfo(
        name: interfaceItem.name,
        addresses: addresses,
      ),
    );
  }
  return result;
}

/// 加载本机网卡并打开本机 IP 信息弹窗。
///
/// 小屏使用纵向布局的居中面板，大屏使用通用边框弹窗并排展示二维码与网卡信息。
Future<void> showNetworkAddressDialog(BuildContext context) async {
  final interfaces = await NetworkUtil.listInterfaces();
  if (!context.mounted) {
    return;
  }
  final infos = resolveDeviceInterfaceInfos(interfaces);
  if (context.isCompactScreen) {
    dialogManager.open(
      context,
      _CompactNetworkAddressDialog(interfaces: infos),
    );
    return;
  }
  dialogManager.frame(
    context,
    icon: MdiIcons.web,
    title: l10n.localIpAddress,
    width: _dialogWidth,
    fitContent: true,
    scrollable: false,
    content: NetworkAddressContent(interfaces: infos),
  );
}

/// 小屏弹窗：纵向排列二维码与网卡信息。
class _CompactNetworkAddressDialog extends StatelessWidget {
  final List<DeviceInterfaceInfo> interfaces;

  const _CompactNetworkAddressDialog({required this.interfaces});

  @override
  Widget build(BuildContext context) {
    final sp = context.cSpacings;
    return CDialogPanel(
      title: l10n.localIpAddress,
      maxWidth: CDialogPanel.defaultMaxWidth,
      maxHeight: context.media.size.height * _compactHeightRatio,
      insetPadding: EdgeInsets.symmetric(horizontal: sp.sp5, vertical: sp.sp6),
      padding: EdgeInsets.all(sp.sp6),
      body: SingleChildScrollView(
        child: NetworkAddressContent(interfaces: interfaces),
      ),
      actions: [
        CButton(
          label: l10n.close,
          tone: .plain,
          onPressed: () => Navigator.of(context).pop(),
        ),
      ],
    );
  }
}

/// 二维码与本机网卡信息主体；按屏幕宽度切换纵向/左右布局。
class NetworkAddressContent extends ConsumerWidget {
  final List<DeviceInterfaceInfo> interfaces;

  const NetworkAddressContent({super.key, required this.interfaces});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (interfaces.isEmpty) {
      return const SizedBox(
        height: 180,
        child: Center(
          child: EmptyContent(size: 80),
        ),
      );
    }
    final localDeviceInfo = ref.read(localDeviceInfoProvider).requireValue;
    final qrContent = QRDeviceConnectionInfo(
      id: localDeviceInfo.self.guid,
      interfaces: interfaces,
    );
    final qr = _buildQrCode(qrContent);
    final infoList = _buildInterfaceList(context);
    if (context.isCompactScreen) {
      return Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(child: qr),
          SizedBox(height: context.cSpacings.sp4),
          infoList,
        ],
      );
    }
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        qr,
        SizedBox(width: context.cSpacings.sp6),
        Expanded(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxHeight: _infoListMaxHeight),
            child: SingleChildScrollView(child: infoList),
          ),
        ),
      ],
    );
  }

  /// 构建设备连接二维码。
  Widget _buildQrCode(QRDeviceConnectionInfo qrContent) {
    return SizedBox(
      width: _qrSize,
      height: _qrSize,
      child: QrImageView(
        data: jsonEncode(qrContent),
        eyeStyle: const QrEyeStyle(
          eyeShape: QrEyeShape.square,
          color: Colors.blueGrey,
        ),
        dataModuleStyle: const QrDataModuleStyle(color: Colors.blueGrey),
      ),
    );
  }

  /// 网卡名称与 IPv4 地址列表，地址支持一键复制。
  Widget _buildInterfaceList(BuildContext context) {
    final theme = context.currentTheme;
    final sp = context.cSpacings;
    final colors = context.appColors;
    final rows = <Widget>[];
    for (var index = 0; index < interfaces.length; index++) {
      final interfaceItem = interfaces[index];
      if (index > 0) {
        rows.add(SizedBox(height: sp.sp4));
      }
      rows.add(
        Text(
          interfaceItem.name,
          style: theme.textTheme.titleSmall?.copyWith(
            fontWeight: FontWeight.w600,
            color: colors.ink2,
          ),
        ),
      );
      rows.add(SizedBox(height: sp.sp1));
      for (final address in interfaceItem.addresses) {
        rows.add(
          Row(
            children: [
              CopyIconButton(
                onClick: () {
                  clipboardManager.copy(ClipboardContentType.text, address);
                },
              ),
              SizedBox(width: sp.sp1),
              Expanded(
                // 锚点只包住地址文本：气泡按锚点框居中，若包住整行会居中到行宽中心，
                // 偏离地址并压到下一个网卡标题上。
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: CTooltip(
                    message: address,
                    child: Text(
                      address,
                      style: theme.textTheme.bodyMedium,
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      }
    }
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: rows,
    );
  }
}
