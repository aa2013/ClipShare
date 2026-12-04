import 'package:clipshare/l10n/l10n.dart';
import 'package:clipshare_ui/clipshare_ui.dart';
import 'package:flutter/material.dart';

/// 宽屏主区底部状态条。
class WideStatusBar extends StatelessWidget {
  const WideStatusBar({
    super.key,
    required this.onlineCount,
    required this.syncing,
    required this.syncSeq,
    required this.syncTotal,
    required this.transferring,
    required this.transferPercent,
    this.transferSpeed,
    this.version,
    this.onOnlineTap,
    this.onTransferTap,
  });

  final int onlineCount;
  final bool syncing;
  final int syncSeq;
  final int syncTotal;
  final bool transferring;
  final int transferPercent;
  final String? transferSpeed;
  final String? version;
  final VoidCallback? onOnlineTap;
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
            CTooltip(
              message: l10n.onlineDevices,
              child: _StatusTap(
                onTap: onOnlineTap,
                child: CDeviceTag(count: onlineCount),
              ),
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
                  ? _StatusTap(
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
          ],
        ),
      ),
    );
  }
}

/// 状态条可点击区域，悬停显示手型光标。
class _StatusTap extends StatelessWidget {
  const _StatusTap({super.key, required this.child, this.onTap});

  final Widget child;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    if (onTap == null) {
      return child;
    }
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: child,
      ),
    );
  }
}
