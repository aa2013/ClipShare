import 'package:clipshare/features/home/utils/sync_progress_devices.dart';
import 'package:clipshare/features/home/widgets/status_bar/wide_status_devices_popover.dart';
import 'package:clipshare/features/home/widgets/status_bar/wide_status_sync_popover.dart';
import 'package:clipshare/features/home/widgets/status_bar/wide_status_transfer.dart';
import 'package:clipshare/features/home/widgets/status_bar/wide_status_transfer_tag.dart';
import 'package:clipshare/features/home/widgets/status_bar/wide_status_transfers_popover.dart';
import 'package:clipshare/l10n/l10n.dart';
import 'package:clipshare/shared/extensions/number_extension.dart';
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
    required this.syncCompleted,
    required this.syncSeq,
    required this.syncTotal,
    required this.betaInfo,
    this.syncDevices = const [],
    this.transfers = const [],
    this.version,
    this.onManageDevices,
    this.onStopTransfer,
    this.onOpenTransferQueue,
  });

  /// 在线设备清单；数量与弹层内容共用同一数据源。
  final List<WideStatusDevice> devices;

  /// 是否正在补数。
  final bool syncing;

  /// 是否处于补数完成态保持期。
  final bool syncCompleted;

  final int syncSeq;
  final int syncTotal;

  /// 同步弹层中的各设备补数进度。
  final List<SyncProgressDevice> syncDevices;

  /// 传输弹层中的任务快照，左侧状态位据此聚合展示。
  final List<WideStatusTransfer> transfers;
  final String? version;

  /// Beta 标记；开启时右下角改展示 Beta 名称并带徽标。
  final BetaInfo betaInfo;

  /// 设备弹层底部「管理设备」入口。
  final VoidCallback? onManageDevices;

  /// 传输弹层中终止单条任务。
  final ValueChanged<String>? onStopTransfer;

  /// 传输弹层底部「传输队列」入口。
  final VoidCallback? onOpenTransferQueue;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final sp = context.cSpacings;
    final syncPercent = syncTotal == 0 ? 0.0 : syncSeq / syncTotal * 100;
    final showSync = syncing || syncCompleted;
    final transferStatus = _buildTransferStatus(context);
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
            if (showSync) ...[
              SizedBox(width: sp.sp2),
              Container(width: 1, height: 12, color: colors.line2),
              SizedBox(width: sp.sp2),
              WideStatusSyncPopover(
                devices: syncDevices,
                trigger: CProgressStatus(
                  percent: syncPercent,
                  complete: syncCompleted,
                  label: l10n.homeAppBarSyncingProgressText,
                  doneLabel: l10n.syncComplete,
                  value: Text('$syncSeq/$syncTotal'),
                ),
              ),
            ],
            const Spacer(),
            if (transferStatus != null) ...[
              transferStatus,
              SizedBox(width: sp.sp2),
            ],
            WideStatusTransfersPopover(
              transfers: transfers,
              onStopTransfer: onStopTransfer,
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

  /// 传输状态位：有进行中任务时展示聚合进度与速度，仅有完成任务时展示完成态；
  /// 空闲时返回 null，不占位。
  Widget? _buildTransferStatus(BuildContext context) {
    final running = [for (final transfer in transfers) if (transfer.running) transfer];
    if (running.isNotEmpty) {
      final avgPercent = running.fold(0.0, (sum, item) => sum + item.percent) / running.length;
      final avgSpeed = running.fold(0.0, (sum, item) => sum + item.speed) / running.length;
      return CProgressStatus(
        percent: avgPercent,
        label: l10n.fileTransferring,
        doneLabel: l10n.transferComplete,
        value: _buildSpeedValue(context, avgSpeed),
      );
    }
    if (transfers.any((transfer) => transfer.done)) {
      return CProgressStatus(
        percent: 100,
        complete: true,
        label: l10n.fileTransferring,
        doneLabel: l10n.transferComplete,
      );
    }
    return null;
  }

  /// 传输读数：轻量分隔点 + 聚合速度文案。
  Widget _buildSpeedValue(BuildContext context, double speed) {
    final colors = context.appColors;
    return Text.rich(
      TextSpan(
        children: [
          TextSpan(text: '· ', style: TextStyle(color: colors.faint)),
          TextSpan(text: '${speed.round().sizeStr}/s'),
        ],
      ),
    );
  }
}
