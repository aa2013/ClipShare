import 'package:clipshare/core/database/tables/device.dart';
import 'package:clipshare/core/services/device/device_provider.dart';
import 'package:clipshare/core/services/device/local_device_info_provider.dart';
import 'package:clipshare/core/services/history/missing_data_sync_progress_provider.dart';
import 'package:clipshare/core/services/transport/file/enums/file_transfer_state.dart';
import 'package:clipshare/core/services/transport/file/file_transfer_provider.dart';
import 'package:clipshare/features/file_transfer/providers/send_compose_provider.dart';
import 'package:clipshare/features/file_transfer/utils/transfer_task_display.dart';
import 'package:clipshare/features/file_transfer/widgets/transfer_queue_dialog.dart';
import 'package:clipshare/features/home/providers/home_page_index_provider.dart';
import 'package:clipshare/features/home/widgets/status_bar/wide_status_bar.dart';
import 'package:clipshare/features/home/widgets/status_bar/wide_status_device.dart';
import 'package:clipshare/features/home/widgets/status_bar/wide_status_transfer.dart';
import 'package:clipshare/l10n/l10n.dart';
import 'package:clipshare/shared/extensions/number_extension.dart';
import 'package:clipshare/shared/extensions/platform_extension.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// 宽屏底部状态条的数据接入层。
class WideStatusBarHost extends ConsumerWidget {
  const WideStatusBarHost({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final deviceState = ref.watch(deviceProvider).value;
    final registry = deviceState?.registry;
    final devices = [
      for (final device in deviceState?.onlineAndPairedList ?? const <Device>[])
        WideStatusDevice(
          name: device.displayName,
          platform: PlatformType(device.type),
          protocol: registry?.getProtocol(device.guid) ?? .direct,
        ),
    ];
    final syncProgress = ref.watch(missingDataSyncProgressProvider);
    final tasks = ref.watch(fileTransferProvider);
    final version = ref.watch(localDeviceInfoProvider).value?.appVersion;
    final activeTransfers = tasks
        .where(
          (task) => task.state == .pending || task.state == .transferring,
        )
        .toList();
    final totalBytes = activeTransfers.fold<int>(
      0,
      (sum, task) => sum + task.totalSize,
    );
    final doneBytes = activeTransfers.fold<int>(
      0,
      (sum, task) => sum + task.transferredBytes,
    );
    final transferPercent = totalBytes == 0 ? 0 : (doneBytes / totalBytes * 100).round();
    final speed = activeTransfers.fold<double>(
      0,
      (sum, task) => sum + task.speed,
    );
    final sortedTasks = [...tasks]..sort(compareTransferTask);
    final board = ref.read(fileTransferProvider.notifier);
    final compose = ref.read(sendComposeProvider.notifier);
    return WideStatusBar(
      devices: devices,
      syncing: syncProgress.syncing,
      syncSeq: syncProgress.sumSeq,
      syncTotal: syncProgress.sumTotal,
      transferring: activeTransfers.isNotEmpty,
      transferPercent: transferPercent,
      transferSpeed: speed > 0 ? '${speed.sizeStr}/s' : null,
      transfers: [
        for (final task in sortedTasks)
          WideStatusTransfer(
            id: task.id,
            name: transferTaskDisplayName(task),
            percent: task.progress * 100,
            speedText: task.state == .transferring && task.speed > 0 ? '${task.speed.sizeStr}/s' : null,
            stateLabel: _transferStateLabel(task.state),
            cancellable: task.cancellable,
          ),
      ],
      version: version == null ? null : 'v${version.name}',
      onManageDevices: () => _goPage(ref, devicePageIndex),
      onStopTransfer: board.cancelTask,
      onSendFiles: compose.openOverlay,
      onOpenTransferQueue: () => showTransferQueueDialog(context),
    );
  }

  /// 非传输中任务在弹层里的状态文案；传输中由速度文案承担。
  String? _transferStateLabel(FileTransferState state) {
    return switch (state) {
      .pending => l10n.waitingTransfer,
      .canceled => l10n.transferCanceled,
      .error => l10n.failed,
      .transferring || .done => null,
    };
  }

  void _goPage(WidgetRef ref, int pageIndex) {
    final pageIndexNotifier = ref.read(homePageIndexProvider.notifier);
    pageIndexNotifier.set(pageIndex);
  }
}
