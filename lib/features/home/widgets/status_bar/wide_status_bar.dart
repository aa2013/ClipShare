import 'package:clipshare/core/constants/app_constants.dart';
import 'package:clipshare/features/home/widgets/status_bar/wide_status_devices_popover.dart';
import 'package:clipshare/features/home/widgets/status_bar/wide_status_tap.dart';
import 'package:clipshare/l10n/l10n.dart';
import 'package:clipshare_ui/clipshare_ui.dart';
import 'package:flutter/material.dart';

import 'wide_status_device.dart';

/// 宽屏主区底部状态条。
class WideStatusBar extends StatelessWidget {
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
                  : Text(
                      version ?? '',
                      key: const ValueKey('version'),
                      style: TextStyle(
                        fontSize: 11,
                        color: colors.faint.withValues(alpha: 0.75),
                      ),
                    ),
            ),
            if (beta) ...[
              SizedBox(width: sp.sp1),
              const _BetaBadge(),
            ],
          ],
        ),
      ),
    );
  }
}

/// 底栏右下角的 Beta 标识：16 高、8 圆角胶囊，品牌色低透明度着色做底，
/// 随舞台背景自适应深浅，有标签轮廓又不显白块；文字用同色系深色。
/// 与版本号同处一行且不随版本号/传输状态切换。
class _BetaBadge extends StatelessWidget {
  const _BetaBadge();

  /// 胶囊底色的品牌色透明度
  static const double _tintAlpha = 0.14;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final radii = context.cRadii;
    return Container(
      height: 16,
      padding: const EdgeInsets.symmetric(horizontal: 5),
      decoration: BoxDecoration(
        color: colors.brand.withValues(alpha: _tintAlpha),
        borderRadius: radii.borderMd,
      ),
      child: Center(
        widthFactor: 1,
        child: Text(
          'Beta',
          style: TextStyle(
            fontSize: 11,
            height: 1.0,
            color: colors.brandSoftInk,
          ),
        ),
      ),
    );
  }
}
