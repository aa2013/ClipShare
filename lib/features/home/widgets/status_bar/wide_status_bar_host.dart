import 'package:clipshare/core/database/tables/device.dart';
import 'package:clipshare/core/services/device/device_provider.dart';
import 'package:clipshare/core/services/device/local_device_info_provider.dart';
import 'package:clipshare/core/services/history/missing_data_sync_progress_provider.dart';
import 'package:clipshare/core/services/transport/file/file_transfer_provider.dart';
import 'package:clipshare/features/file_transfer/widgets/transfer_queue_dialog.dart';
import 'package:clipshare/features/home/providers/home_page_index_provider.dart';
import 'package:clipshare/features/home/utils/sync_progress_devices.dart';
import 'package:clipshare/features/home/widgets/status_bar/wide_status_bar.dart';
import 'package:clipshare/features/home/widgets/status_bar/wide_status_device.dart';
import 'package:clipshare/features/home/widgets/status_bar/wide_status_transfer.dart';
import 'package:clipshare/shared/constants/version_constants.dart';
import 'package:clipshare/shared/extensions/platform_extension.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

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
    final syncDevices = buildSyncProgressDevices(syncProgress, deviceState);
    final tasks = ref.watch(fileTransferProvider);
    final version = ref.watch(localDeviceInfoProvider).value?.appVersion;
    final sortedTasks = [...tasks]..sort();
    final board = ref.read(fileTransferProvider.notifier);
    return WideStatusBar(
      devices: devices,
      syncing: syncProgress.syncing,
      syncCompleted: syncProgress.completed,
      syncSeq: syncProgress.sumSeq,
      syncTotal: syncProgress.sumTotal,
      syncDevices: syncDevices,
      betaInfo: betaInfo,
      transfers: [
        for (final task in sortedTasks)
          WideStatusTransfer(
            id: task.id,
            name: task.displayName,
            percent: task.progress * 100,
            speed: task.speed,
            state: task.state,
            stateLabel: task.state.stateLabel,
            cancellable: task.cancellable,
          ),
      ],
      version: version == null ? null : 'v${version.name}',
      onManageDevices: () => _goPage(ref, devicePageIndex),
      onStopTransfer: board.cancelTask,
      onOpenTransferQueue: () => showTransferQueueDialog(context),
    );
  }

  void _goPage(WidgetRef ref, int pageIndex) {
    final pageIndexNotifier = ref.read(homePageIndexProvider.notifier);
    pageIndexNotifier.set(pageIndex);
  }
}
