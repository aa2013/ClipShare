import 'package:clipshare/core/services/transport/file/models/file_transfer_task.dart';
import 'package:clipshare/features/file_transfer/utils/transfer_task_display.dart';
import 'package:clipshare/features/file_transfer/widgets/transfer_row_container.dart';
import 'package:clipshare/l10n/l10n.dart';
import 'package:clipshare/shared/extensions/number_extension.dart';
import 'package:clipshare_ui/clipshare_ui.dart';
import 'package:material_ui/material_ui.dart';

/// 传输任务行：文件名 + 对端方向 + 停止钮，下方双层进度条。
class TransferTaskCard extends StatelessWidget {
  final FileTransferTask task;

  /// 终止回调；为 null 时不展示终止按钮
  final VoidCallback? onCancel;

  /// 展示名剔除的路径前缀；为空时剔除顶层目录（组内逐层传递以体现层级）
  final String? displayPrefix;

  /// 是否绘制淡色底；作为分组行内子项时关闭，避免嵌套淡底叠加。
  final bool tinted;

  const TransferTaskCard({
    super.key,
    required this.task,
    this.onCancel,
    this.displayPrefix,
    this.tinted = true,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final sp = context.cSpacings;
    return TransferRowContainer(
      tinted: tinted,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  _displayName,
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
              SizedBox(width: sp.sp2),
              Text(
                _peerLabel,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 12,
                  height: 1.2,
                  color: colors.muted,
                ),
              ),
              if (onCancel != null && task.cancellable) ...[
                SizedBox(width: sp.sp1),
                CIconButton(
                  size: .sm,
                  tooltip: l10n.stop,
                  onPressed: onCancel,
                  icon: const Icon(Icons.stop_rounded),
                ),
              ],
            ],
          ),
          SizedBox(height: sp.sp1),
          CXferBar(
            value: task.progress * 100,
            left: '${task.transferredBytes.sizeStr} / ${task.totalSize.sizeStr}',
            right: _rightLabel,
            error: task.state == .error,
          ),
        ],
      ),
    );
  }

  /// 对端方向：发送给 / 来自某设备
  String get _peerLabel {
    if (task.direction == .send) {
      return l10n.transferQueueTo(task.devName);
    }
    return l10n.transferQueueFrom(task.devName);
  }

  /// 进度条右值：传输中展示实时速度，其余按状态展示文案
  String get _rightLabel {
    if (task.state == .pending) {
      return l10n.waitingTransfer;
    }
    if (task.state == .canceled) {
      return l10n.transferCanceled;
    }
    if (task.state == .error) {
      return l10n.failed;
    }
    if (task.speed <= 0) {
      return '';
    }
    return '${task.speed.sizeStr}/s';
  }

  /// 展示名：剔除 [displayPrefix]（缺省为顶层目录）后的相对路径以体现层级，无目录时展示基本名
  String get _displayName {
    final prefix = displayPrefix ?? task.groupKey;
    if (prefix != null && prefix.isNotEmpty && task.fileName.startsWith('$prefix/')) {
      return task.fileName.substring(prefix.length + 1);
    }
    return transferTaskDisplayName(task);
  }
}
