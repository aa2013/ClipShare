import 'package:clipshare/l10n/l10n.dart';
import 'package:clipshare_ui/clipshare_ui.dart';
import 'package:flutter/material.dart';

import 'wide_status_device.dart';
import 'wide_status_device_row.dart';
import 'wide_status_manage_row.dart';

/// 底栏在线设备弹层：悬浮展开设备清单，底部提供「管理设备」入口。
class WideStatusDevicesPopover extends StatelessWidget {
  /// 弹层宽度，与原型设备清单的 min-width 保持一致。
  static const double _panelWidth = 232;

  /// 在线设备清单；数量与列表内容共用同一数据源。
  final List<WideStatusDevice> devices;

  /// 「管理设备」点击回调。
  final VoidCallback? onManageDevices;

  const WideStatusDevicesPopover({
    super.key,
    required this.devices,
    this.onManageDevices,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final sp = context.cSpacings;
    return CPopover(
      trigger: CPopoverTrigger.hover,
      minWidth: _panelWidth,
      maxWidth: _panelWidth,
      padding: EdgeInsets.symmetric(horizontal: sp.sp1, vertical: sp.sp1),
      triggerBuilder: (context, _, toggle) {
        return GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: toggle,
          child: CDeviceTag(count: devices.length),
        );
      },
      contentBuilder: (context, close) {
        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: EdgeInsets.fromLTRB(sp.sp2, sp.sp1, sp.sp2, sp.sp2),
              child: Text(
                l10n.onlineDevices,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: colors.muted,
                ),
              ),
            ),
            if (devices.isEmpty)
              Padding(
                padding: EdgeInsets.symmetric(horizontal: sp.sp2, vertical: sp.sp3),
                child: Text(
                  l10n.noOnlineDevices,
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 11, color: colors.muted),
                ),
              )
            else
              for (final device in devices) WideStatusDeviceRow(device: device),
            WideStatusManageRow(
              onTap: () {
                close();
                onManageDevices?.call();
              },
            ),
          ],
        );
      },
    );
  }
}
