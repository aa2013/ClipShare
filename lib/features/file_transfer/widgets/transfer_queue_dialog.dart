import 'dart:async';

import 'package:clipshare/core/services/transport/file/file_transfer_provider.dart';
import 'package:clipshare/core/services/transport/file/models/file_transfer_task.dart';
import 'package:clipshare/features/file_transfer/providers/send_compose_provider.dart';
import 'package:clipshare/features/file_transfer/utils/pending_file_picker.dart';
import 'package:clipshare/features/file_transfer/utils/transfer_task_display.dart';
import 'package:clipshare/l10n/l10n.dart';
import 'package:clipshare/shared/extensions/number_extension.dart';
import 'package:clipshare/shared/models/dialog_actions.dart';
import 'package:clipshare/shared/utils/dialog.dart';
import 'package:clipshare/shared/utils/toast.dart';
import 'package:clipshare_ui/clipshare_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// 传输队列弹窗宽度，与宽屏设置弹窗同尺寸。
const double _queueDialogWidth = 720;

/// 传输队列弹窗高度。
const double _queueDialogHeight = 520;

/// 打开传输队列弹窗。
///
/// 大屏低频查看面：发送/接收双向分段切换，入口为底栏传输弹层；
/// 底部按钮为从本地选择文件，选到文件后不关闭本弹窗并打开待发送弹窗。
void showTransferQueueDialog(BuildContext context) {
  late final DialogController dialog;
  dialog = dialogManager.frame(
    context,
    title: l10n.transferQueue,
    width: _queueDialogWidth,
    height: _queueDialogHeight,
    scrollable: false,
    // 选择文件不自动关闭本弹窗，由选择结果决定后续行为。
    autoDismiss: false,
    actions: DialogActions(
      confirm: DialogAction(
        text: l10n.chooseFromLocal,
        leading: const Icon(Icons.folder_open),
        onPressed: () {
          final dialogContext = dialog.key.currentContext;
          if (dialogContext == null) {
            return;
          }
          unawaited(_pickFilesToSend(dialogContext));
        },
      ),
    ),
    content: const TransferQueueContent(),
  );
}

/// 传输队列弹窗内从系统选择文件：不关闭当前弹窗，有文件则加入待发并打开待发送弹窗。
Future<void> _pickFilesToSend(BuildContext dialogContext) async {
  final container = ProviderScope.containerOf(dialogContext, listen: false);
  final result = await pickPendingFilesFromSystem();
  if (result == null) {
    return;
  }
  if (result.failedCount > 0 && dialogContext.mounted) {
    toast.warn(dialogContext, l10n.failedToLoad);
  }
  if (result.files.isEmpty) {
    return;
  }
  final compose = container.read(sendComposeProvider.notifier);
  compose.addFiles(result.files);
  compose.openOverlay();
}

/// 传输队列正文：发送/接收两向分段切换，各向按状态优先排序展示任务。
class TransferQueueContent extends ConsumerStatefulWidget {
  const TransferQueueContent({super.key});

  @override
  ConsumerState<TransferQueueContent> createState() => _TransferQueueContentState();
}

class _TransferQueueContentState extends ConsumerState<TransferQueueContent> {
  static const _sendTabIndex = 0;

  /// 当前分段；弹窗每次打开都会重建，默认落在发送向。
  var _tabIndex = _sendTabIndex;

  FileTransferNotifier get _board => ref.read(fileTransferProvider.notifier);

  @override
  Widget build(BuildContext context) {
    final sp = context.cSpacings;
    final tasks = ref.watch(fileTransferProvider);
    final sends = tasks.where((task) => task.direction == .send).toList();
    final receives = tasks.where((task) => task.direction == .receive).toList();
    sends.sort(compareTransferTask);
    receives.sort(compareTransferTask);
    final sendTab = _tabIndex == _sendTabIndex;
    final list = sendTab ? sends : receives;
    final hasFailed = list.any((task) => task.state == .canceled || task.state == .error);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            CSeg.fromStrings(
              selectedIndex: _tabIndex,
              options: [
                l10n.transferQueueSendTab(sends.length),
                l10n.transferQueueReceiveTab(receives.length),
              ],
              onChanged: (index) => setState(() => _tabIndex = index),
            ),
            const Spacer(),
            if (hasFailed)
              CButton(
                size: .sm,
                tone: .plain,
                label: l10n.clearFailedTransfers,
                onPressed: () => _board.clearFailed(sendTab ? .send : .receive),
              ),
          ],
        ),
        SizedBox(height: sp.sp3),
        Expanded(
          child: list.isEmpty
              ? CEmpty(
                  text: sendTab ? l10n.transferQueueEmptySend : l10n.transferQueueEmptyReceive,
                )
              : ListView.separated(
                  padding: EdgeInsets.symmetric(vertical: sp.sp1),
                  itemCount: list.length,
                  separatorBuilder: (context, index) => SizedBox(height: sp.sp1),
                  itemBuilder: (context, index) {
                    final task = list[index];
                    return TransferQueueRow(
                      task: task,
                      onStop: task.cancellable ? () => _board.cancelTask(task.id) : null,
                    );
                  },
                ),
        ),
      ],
    );
  }
}

/// 队列单行：文件图标 + 文件名/对端方向 + 终止或状态，下方双层进度条。
class TransferQueueRow extends StatelessWidget {
  /// 图标容器边长，与底栏设备清单行保持同一尺度。
  static const double _iconBoxSize = 32;

  final FileTransferTask task;

  /// 终止回调；不可终止的任务为 null。
  final VoidCallback? onStop;

  const TransferQueueRow({
    super.key,
    required this.task,
    this.onStop,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final sp = context.cSpacings;
    final radii = context.cRadii;
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: sp.sp1, vertical: sp.sp2),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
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
                  size: 16,
                  color: colors.ink,
                ),
              ),
              SizedBox(width: sp.sp3),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      transferTaskDisplayName(task),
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
                      _peerLabel,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 11,
                        height: 1.2,
                        color: colors.muted,
                      ),
                    ),
                  ],
                ),
              ),
              SizedBox(width: sp.sp2),
              _buildTrailing(context),
            ],
          ),
          SizedBox(height: sp.sp1),
          CXferBar(
            value: task.progress * 100,
            left: '${task.transferredBytes.sizeStr} / ${task.totalSize.sizeStr}',
            right: _rightLabel,
          ),
        ],
      ),
    );
  }

  /// 对端方向副行。
  String get _peerLabel {
    if (task.direction == .send) {
      return l10n.transferQueueTo(task.devName);
    }
    return l10n.transferQueueFrom(task.devName);
  }

  /// 进度条右值：排队中提示等待，传输中展示速度与剩余时间，其余由行尾文案自明。
  String get _rightLabel {
    if (task.state == .pending) {
      return l10n.waitingTransfer;
    }
    if (task.state != .transferring || task.speed <= 0) {
      return '';
    }
    final remainingSeconds = ((task.totalSize - task.transferredBytes) / task.speed).ceil();
    return '${task.speed.sizeStr}/s · ${remainingSeconds.to24HFormatStr}';
  }

  /// 行尾：可终止任务显示停止钮，其余按状态展示文案或完成图标。
  Widget _buildTrailing(BuildContext context) {
    final colors = context.appColors;
    final onStop = this.onStop;
    if (onStop != null) {
      return CIconButton(
        size: .sm,
        tooltip: l10n.stop,
        onPressed: onStop,
        icon: const Icon(Icons.stop_rounded),
      );
    }
    final label = switch (task.state) {
      .pending => l10n.waitingTransfer,
      .canceled => l10n.transferCanceled,
      .error => l10n.failed,
      .done => null,
      .transferring => null,
    };
    if (task.state == .done) {
      return Icon(
        Icons.check_circle_outline,
        size: 16,
        color: colors.online,
      );
    }
    if (label == null) {
      return const SizedBox.shrink();
    }
    return Text(
      label,
      style: TextStyle(
        fontSize: 11,
        color: task.state == .error ? colors.danger : colors.muted,
      ),
    );
  }
}
