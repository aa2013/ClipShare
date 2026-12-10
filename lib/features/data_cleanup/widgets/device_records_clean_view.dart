import 'dart:async';

import 'package:clipshare/features/data_cleanup/providers/data_cleanup_page_provider.dart';
import 'package:clipshare/features/data_cleanup/widgets/data_cleanup_card.dart';
import 'package:clipshare/features/data_cleanup/widgets/data_cleanup_device_chips.dart';
import 'package:clipshare/features/data_cleanup/widgets/data_cleanup_filter_row.dart';
import 'package:clipshare/features/settings/widgets/card/setting_card.dart';
import 'package:clipshare/l10n/l10n.dart';
import 'package:clipshare/l10n/l10n_provider.dart';
import 'package:clipshare/shared/models/dialog_actions.dart';
import 'package:clipshare/shared/utils/dialog.dart';
import 'package:clipshare/shared/utils/toast.dart';
import 'package:clipshare_ui/clipshare_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// 设备记录清理：针对已选设备清理同步记录与操作记录。
///
/// 设备选择与手动清理共用，本分类内提供同一份设备 chip 行。
class DeviceRecordsCleanView extends ConsumerStatefulWidget {
  const DeviceRecordsCleanView({super.key});

  @override
  ConsumerState<DeviceRecordsCleanView> createState() => _DeviceRecordsCleanViewState();
}

class _DeviceRecordsCleanViewState extends ConsumerState<DeviceRecordsCleanView> {
  /// 未选设备时直接提示先选设备；已选时弹出 [text] 确认，确认后执行 [clean]。
  void _confirmClean(String text, void Function(BuildContext context) clean) {
    final hasDevices = ref.read(dataCleanupPageProvider).selectedDevs.isNotEmpty;
    if (!hasDevices) {
      toast.warn(context, l10n.pleaseSelectDevices);
      return;
    }
    final tips = dialogManager.tips(
      context,
      text: text,
      actions: DialogActions(
        cancel: const DialogAction(),
        confirm: DialogAction(onPressed: () => clean(context)),
      ),
    );
    unawaited(tips);
  }

  @override
  Widget build(BuildContext context) {
    ref.watch(appLocalizationsProvider);
    final notifier = ref.read(dataCleanupPageProvider.notifier);
    final sp = context.cSpacings;
    return ListView(
      padding: EdgeInsets.only(bottom: sp.sp4),
      children: [
        DataCleanupCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              DataCleanupFilterRow(
                label: l10n.filterByDevice,
                child: const DataCleanupDeviceChips(),
              ),
              _buildCleanRow(
                title: l10n.syncRecordsCleanBtn,
                description: l10n.syncRecordsCleaningConfirmation,
                onPressed: () => _confirmClean(
                  l10n.syncRecordsCleaningConfirmation,
                  notifier.cleanDeviceSyncRecords,
                ),
              ),
              _buildCleanRow(
                title: l10n.optionRecordsCleanBtn,
                description: l10n.optionRecordsCleaningConfirmation,
                onPressed: () => _confirmClean(
                  l10n.optionRecordsCleaningConfirmation,
                  notifier.cleanDeviceOperationRecords,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  /// 标题 + 说明 + 右侧清理按钮的危险操作行。
  Widget _buildCleanRow({
    required String title,
    required String description,
    required VoidCallback onPressed,
  }) {
    final sp = context.cSpacings;
    return SettingCard<int>(
      title: Text(title),
      description: Text(description),
      value: 0,
      tappable: false,
      padding: EdgeInsets.symmetric(vertical: sp.sp2),
      action: (_) => CButton(
        size: .sm,
        tone: .danger,
        label: l10n.cleanUp,
        onPressed: onPressed,
      ),
    );
  }
}
