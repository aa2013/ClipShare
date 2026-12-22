import 'package:clipshare/features/home/utils/sync_progress_devices.dart';
import 'package:clipshare/l10n/l10n.dart';
import 'package:clipshare_ui/clipshare_ui.dart';
import 'package:material_ui/material_ui.dart';

import 'wide_status_device_row.dart';

/// 底栏同步弹层：悬浮展开各设备的补数进度。
class WideStatusSyncPopover extends StatelessWidget {
  /// 弹层宽度，对齐原型同步弹层的 300px 下限。
  static const double _panelWidth = 300;

  /// 各设备补数进度清单。
  final List<SyncProgressDevice> devices;

  /// 触发弹层的同步状态位。
  final Widget trigger;

  const WideStatusSyncPopover({
    super.key,
    required this.devices,
    required this.trigger,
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
      triggerBuilder: (context, _, toggle) => GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: toggle,
        child: trigger,
      ),
      contentBuilder: (context, close) {
        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: EdgeInsets.fromLTRB(sp.sp2, sp.sp1, sp.sp2, sp.sp2),
              child: Text(
                l10n.syncDeviceProgress,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: colors.muted,
                ),
              ),
            ),
            for (final device in devices)
              WideStatusDeviceRow(
                device: device.device,
                trailing: CProgressStatus(
                  percent: device.percent,
                  size: 16,
                  label: l10n.homeAppBarSyncingProgressText,
                  doneLabel: l10n.syncComplete,
                  value: Text('${device.seq}/${device.total}'),
                ),
              ),
          ],
        );
      },
    );
  }
}
