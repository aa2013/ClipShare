import 'package:clipshare/core/database/tables/device.dart';
import 'package:clipshare/core/services/device/device_provider.dart';
import 'package:clipshare/core/services/device/local_device_info_provider.dart';
import 'package:clipshare/core/services/history/missing_data_sync_progress_provider.dart';
import 'package:clipshare/core/services/transport/file/file_transfer_provider.dart';
import 'package:clipshare/features/home/providers/home_page_index_provider.dart';
import 'package:clipshare/features/home/widgets/status_bar/wide_status_bar.dart';
import 'package:clipshare/features/home/widgets/status_bar/wide_status_device.dart';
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
    final transfers = ref.watch(fileTransferProvider);
    final version = ref.watch(localDeviceInfoProvider).value?.appVersion;
    final activeTransfers = transfers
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
    return WideStatusBar(
      devices: devices,
      syncing: syncProgress.syncing,
      syncSeq: syncProgress.sumSeq,
      syncTotal: syncProgress.sumTotal,
      transferring: activeTransfers.isNotEmpty,
      transferPercent: transferPercent,
      transferSpeed: speed > 0 ? '${speed.sizeStr}/s' : null,
      version: version == null ? null : 'v${version.name}',
      onManageDevices: () => _goPage(ref, devicePageIndex),
      onTransferTap: () => _goPage(ref, fileTransferPageIndex),
    );
  }

  void _goPage(WidgetRef ref, int pageIndex) {
    final pageIndexNotifier = ref.read(homePageIndexProvider.notifier);
    pageIndexNotifier.set(pageIndex);
  }
}
