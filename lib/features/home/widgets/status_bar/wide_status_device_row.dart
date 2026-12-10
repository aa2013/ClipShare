import 'package:clipshare/features/device/widgets/device_platform_icon.dart';
import 'package:clipshare/l10n/l10n.dart';
import 'package:clipshare/shared/enums/transport_protocol.dart';
import 'package:clipshare_ui/clipshare_ui.dart';
import 'package:material_ui/material_ui.dart';

import 'wide_status_device.dart';

/// 弹层中的单条在线设备：平台图标 + 名称/协议两行。
class WideStatusDeviceRow extends StatelessWidget {
  /// 清单行图标容器边长。
  static const double _iconBoxSize = 24;

  final WideStatusDevice device;

  const WideStatusDeviceRow({super.key, required this.device});

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final sp = context.cSpacings;
    final radii = context.cRadii;
    final icon = devicePlatformIconData[device.platform] ?? Icons.devices_other_outlined;
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: sp.sp2, vertical: sp.sp1),
      child: Row(
        children: [
          Container(
            width: _iconBoxSize,
            height: _iconBoxSize,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: colors.surface3,
              borderRadius: radii.borderSm,
            ),
            child: Icon(
              icon,
              size: 14,
              color: colors.ink,
            ),
          ),
          SizedBox(width: sp.sp2),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  device.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                    height: 1.2,
                    color: colors.ink,
                  ),
                ),
                Text(
                  _protocolLabel(device.protocol),
                  style: TextStyle(
                    fontSize: 11,
                    height: 1.2,
                    color: colors.muted,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// 传输协议在清单行中的展示文案。
String _protocolLabel(TransportProtocol protocol) {
  return switch (protocol) {
    .direct => l10n.directConnect,
    .server => l10n.deviceProtocolRelay,
    .webdav => l10n.deviceProtocolWebdav,
    .s3 => l10n.deviceProtocolS3,
  };
}
