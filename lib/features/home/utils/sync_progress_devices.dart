import 'package:clipshare/core/database/tables/device.dart';
import 'package:clipshare/core/services/device/device_provider.dart';
import 'package:clipshare/core/services/history/missing_data_sync_progress_provider.dart';
import 'package:clipshare/features/home/widgets/status_bar/wide_status_device.dart';
import 'package:clipshare/shared/extensions/platform_extension.dart';

/// 各设备同步进度的展示数据：设备身份信息与补数进度。
class SyncProgressDevice {
  /// 设备身份信息。
  final WideStatusDevice device;

  /// 批次内已完成序号。
  final int seq;

  /// 批次总数。
  final int total;

  const SyncProgressDevice({
    required this.device,
    required this.seq,
    required this.total,
  });

  /// 进度百分比（0~100）。
  double get percent => total == 0 ? 0.0 : seq / total * 100;
}

/// 按补数进度条目关联设备记录，查不到设备记录的条目跳过。
List<SyncProgressDevice> buildSyncProgressDevices(
  MissingDataSyncProgressState progress,
  DeviceState? deviceState,
) {
  final registry = deviceState?.registry;
  final devices = <SyncProgressDevice>[];
  for (final entry in progress.entries.entries) {
    final device = deviceState?.getStoredById(entry.key);
    if (device == null) {
      continue;
    }
    devices.add(
      SyncProgressDevice(
        device: WideStatusDevice(
          name: device.displayName,
          platform: PlatformType(device.type),
          protocol: registry?.getProtocol(device.guid) ?? .direct,
        ),
        seq: entry.value.seq,
        total: entry.value.total,
      ),
    );
  }
  return devices;
}
