import 'package:clipshare/features/home/widgets/status_bar/wide_status_devices_popover.dart';
import 'package:clipshare/features/home/widgets/status_bar/wide_status_transfer.dart';
import 'package:clipshare/features/home/widgets/status_bar/wide_status_transfer_tag.dart';
import 'package:clipshare/features/home/widgets/status_bar/wide_status_transfers_popover.dart';
import 'package:clipshare/l10n/l10n.dart';
import 'package:clipshare/shared/models/app/version.dart';
import 'package:clipshare/shared/widgets/app_version_label.dart';
import 'package:clipshare_ui/clipshare_ui.dart';
import 'package:material_ui/material_ui.dart';

import 'wide_status_device.dart';

/// 宽屏主区底部状态条。
class WideStatusBar extends StatelessWidget {
  /// 底栏版本号字号，比正文更小一档。
  static const _versionFontSize = 11.0;

  const WideStatusBar({
    super.key,
    required this.devices,
    required this.syncing,
    required this.syncSeq,
    required this.syncTotal,
    required this.betaInfo,
    this.transfers = const [],
    this.version,
    this.onManageDevices,
    this.onStopTransfer,
    this.onSendFiles,
    this.onOpenTransferQueue,
  });

  /// 在线设备清单；数量与弹层内容共用同一数据源。
  final List<WideStatusDevice> devices;
  final bool syncing;
  final int syncSeq;
  final int syncTotal;

  /// 传输弹层中的任务快照，数量用于状态卡。
  final List<WideStatusTransfer> transfers;
  final String? version;

  /// Beta 标记；开启时右下角改展示 Beta 名称并带徽标。
  final BetaInfo betaInfo;

  /// 设备弹层底部「管理设备」入口。
  final VoidCallback? onManageDevices;

  /// 传输弹层中终止单条任务。
  final ValueChanged<String>? onStopTransfer;

  /// 传输弹层底部「发送文件」入口。
  final VoidCallback? onSendFiles;

  /// 传输弹层底部「传输队列」入口。
  final VoidCallback? onOpenTransferQueue;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final sp = context.cSpacings;
    final syncPercent = syncTotal == 0 ? 0.0 : syncSeq / syncTotal * 100;
    return SizedBox(
      height: 32,
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: sp.sp5),
        child: Row(
          children: [
            WideStatusDevicesPopover(
              devices: devices,
              onManageDevices: onManageDevices,
            ),
            if (syncing) ...[
              SizedBox(width: sp.sp2),
              Container(width: 1, height: 12, color: colors.line2),
              SizedBox(width: sp.sp2),
              CProgressStatus(
                percent: syncPercent,
                label: l10n.homeAppBarSyncingProgressText,
                value: Text('$syncSeq/$syncTotal'),
              ),
            ],
            const Spacer(),
            WideStatusTransfersPopover(
              transfers: transfers,
              onStopTransfer: onStopTransfer,
              onSendFiles: onSendFiles,
              onOpenQueue: onOpenTransferQueue,
              trigger: WideStatusTransferTag(count: transfers.length),
            ),
            SizedBox(width: sp.sp2),
            AppVersionLabel(
              version: version ?? '',
              betaInfo: betaInfo,
              textStyle: TextStyle(
                fontSize: _versionFontSize,
                color: colors.faint.withValues(alpha: 0.75),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
