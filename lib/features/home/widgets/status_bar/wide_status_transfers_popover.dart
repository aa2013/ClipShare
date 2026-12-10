import 'package:clipshare/l10n/l10n.dart';
import 'package:clipshare_ui/clipshare_ui.dart';
import 'package:material_ui/material_ui.dart';

import 'wide_status_manage_row.dart';
import 'wide_status_transfer.dart';

/// 底栏传输弹层：悬浮展开进行中的文件清单，底部提供「发送文件」「传输队列」入口。
class WideStatusTransfersPopover extends StatelessWidget {
  /// 弹层宽度，对齐原型同步/传输弹层的 300px 下限。
  static const double _panelWidth = 300;

  /// 状态行图标容器边长。
  static const double _iconBoxSize = 24;

  /// 弹层中的传输任务快照。
  final List<WideStatusTransfer> transfers;

  /// 触发弹层的状态位（传输进度或空闲版本号）。
  final Widget trigger;

  /// 终止单条任务。
  final ValueChanged<String>? onStopTransfer;

  /// 「发送文件」点击回调。
  final VoidCallback? onSendFiles;

  /// 「传输队列」点击回调。
  final VoidCallback? onOpenQueue;

  const WideStatusTransfersPopover({
    super.key,
    required this.transfers,
    required this.trigger,
    this.onStopTransfer,
    this.onSendFiles,
    this.onOpenQueue,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final sp = context.cSpacings;
    return CPopover(
      trigger: CPopoverTrigger.hover,
      alignEnd: true,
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
                l10n.fileTransfer,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: colors.muted,
                ),
              ),
            ),
            if (transfers.isEmpty)
              CEmpty(
                text: l10n.noActiveTransfers,
                padding: EdgeInsets.symmetric(horizontal: sp.sp2, vertical: sp.sp3),
              )
            else
              for (final transfer in transfers) _buildTransferRow(context, transfer),
            WideStatusManageRow(
              label: l10n.sendFiles,
              onTap: () {
                close();
                onSendFiles?.call();
              },
            ),
            WideStatusManageRow(
              label: l10n.transferQueue,
              showDivider: false,
              onTap: () {
                close();
                onOpenQueue?.call();
              },
            ),
          ],
        );
      },
    );
  }

  /// 单条任务：文件图标 + 文件名 + 环形进度/状态 + 终止钮。
  Widget _buildTransferRow(BuildContext context, WideStatusTransfer transfer) {
    final colors = context.appColors;
    final sp = context.cSpacings;
    final radii = context.cRadii;
    final valueText = transfer.speedText ?? transfer.stateLabel;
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
              Icons.file_present_outlined,
              size: 14,
              color: colors.ink,
            ),
          ),
          SizedBox(width: sp.sp2),
          Expanded(
            child: Text(
              transfer.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w500,
                height: 1.2,
                color: colors.ink,
              ),
            ),
          ),
          SizedBox(width: sp.sp1),
          CProgressStatus(
            percent: transfer.percent,
            size: 16,
            value: valueText == null ? null : Text(valueText),
          ),
          if (transfer.cancellable) ...[
            SizedBox(width: sp.sp1),
            CIconButton(
              size: .sm,
              tooltip: l10n.stop,
              onPressed: () => onStopTransfer?.call(transfer.id),
              icon: const Icon(Icons.stop_rounded),
            ),
          ],
        ],
      ),
    );
  }
}
