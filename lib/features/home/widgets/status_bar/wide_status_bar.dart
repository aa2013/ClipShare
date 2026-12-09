import 'package:clipshare/core/constants/app_constants.dart';
import 'package:clipshare/features/home/widgets/status_bar/wide_status_devices_popover.dart';
import 'package:clipshare/features/home/widgets/status_bar/wide_status_tap.dart';
import 'package:clipshare/l10n/l10n.dart';
import 'package:clipshare/shared/widgets/app_version_label.dart';
import 'package:clipshare_ui/clipshare_ui.dart';
import 'package:flutter/material.dart';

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
    required this.transferring,
    required this.transferPercent,
    this.transferSpeed,
    this.version,
    this.beta = isBeta,
    this.onManageDevices,
    this.onTransferTap,
  });

  /// 在线设备清单；数量与弹层内容共用同一数据源。
  final List<WideStatusDevice> devices;
  final bool syncing;
  final int syncSeq;
  final int syncTotal;
  final bool transferring;
  final int transferPercent;
  final String? transferSpeed;
  final String? version;

  /// 是否在右下角展示 Beta 标识；默认跟随全局 [isBeta] 标记。
  final bool beta;

  /// 设备弹层底部「管理设备」入口。
  final VoidCallback? onManageDevices;
  final VoidCallback? onTransferTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final sp = context.cSpacings;
    final motion = context.cMotion;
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
            AnimatedSwitcher(
              duration: motion.micro,
              child: transferring
                  ? WideStatusTap(
                      key: const ValueKey('transferring'),
                      onTap: onTransferTap,
                      child: CProgressStatus(
                        percent: transferPercent.toDouble(),
                        label: l10n.fileTransferring,
                        value: transferSpeed == null ? null : Text('· $transferSpeed'),
                      ),
                    )
                  : AppVersionLabel(
                      // Beta 徽标不参与版本号/传输状态的切换动画，因此单独渲染。
                      key: const ValueKey('version'),
                      version: version ?? '',
                      showBeta: false,
                      textStyle: TextStyle(
                        fontSize: _versionFontSize,
                        color: colors.faint.withValues(alpha: 0.75),
                      ),
                    ),
            ),
            if (beta) ...[
              SizedBox(width: sp.sp1),
              const AppBetaBadge(),
            ],
          ],
        ),
      ),
    );
  }
}
