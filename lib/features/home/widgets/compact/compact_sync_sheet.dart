import 'package:clipshare/core/services/device/device_provider.dart';
import 'package:clipshare/core/services/history/missing_data_sync_progress_provider.dart';
import 'package:clipshare/features/home/utils/sync_progress_devices.dart';
import 'package:clipshare/features/home/widgets/status_bar/wide_status_device_row.dart';
import 'package:clipshare/l10n/l10n.dart';
import 'package:clipshare_ui/clipshare_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// 小屏各设备同步进度底部面板。
class CompactSyncProgressSheet extends ConsumerStatefulWidget {
  /// 面板是否打开。
  final bool open;

  /// 关闭回调，交给面板遮罩、返回键与握把拖动统一调用。
  final VoidCallback? onClose;

  const CompactSyncProgressSheet({
    super.key,
    required this.open,
    this.onClose,
  });

  @override
  ConsumerState<CompactSyncProgressSheet> createState() => _CompactSyncProgressSheetState();
}

class _CompactSyncProgressSheetState extends ConsumerState<CompactSyncProgressSheet> {
  /// 面板展示用进度快照：保留最近一次非空进度，同步结束后列表不会突然清空。
  var _snapshot = const MissingDataSyncProgressState();

  @override
  Widget build(BuildContext context) {
    final progress = ref.watch(missingDataSyncProgressProvider);
    if (progress.entries.isNotEmpty) {
      _snapshot = progress;
    }
    final deviceState = ref.watch(deviceProvider).value;
    final devices = buildSyncProgressDevices(_snapshot, deviceState);
    final colors = context.appColors;
    final sp = context.cSpacings;
    return CSheet(
      open: widget.open,
      onClose: widget.onClose,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            l10n.syncDeviceProgress,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: colors.ink,
            ),
          ),
          for (final device in devices) ...[
            SizedBox(height: sp.sp3),
            WideStatusDeviceRow(
              device: device.device,
              padding: EdgeInsets.zero,
              trailing: CProgressStatus(
                percent: device.percent,
                size: 16,
                doneLabel: l10n.syncComplete,
                value: Text('${device.seq}/${device.total}'),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
