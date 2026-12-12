import 'package:clipshare/core/database/tables/device.dart';
import 'package:clipshare/features/data_cleanup/providers/data_cleanup_page_provider.dart';
import 'package:clipshare/features/device/widgets/device_platform_icon.dart';
import 'package:clipshare/l10n/l10n.dart';
import 'package:clipshare/shared/extensions/platform_extension.dart';
import 'package:clipshare/shared/widgets/base/inline_choice_chips.dart';
import 'package:clipshare_ui/clipshare_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// 数据清理的设备多选 chip 行，手动清理与设备记录清理共用同一份已选设备。
class DataCleanupDeviceChips extends ConsumerWidget {
  const DataCleanupDeviceChips({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(dataCleanupPageProvider);
    final notifier = ref.read(dataCleanupPageProvider.notifier);
    return InlineChoiceChips(
      options: [
        for (final dev in state.allDevices)
          CPickerOption(
            key: dev.guid,
            label: dev.displayName,
            icon: Icon(resolveDeviceIcon(PlatformType(dev.type))),
          ),
      ],
      selected: state.selectedDevs,
      onChanged: notifier.setSelectedDevs,
      pickerTitle: l10n.pickDevices,
    );
  }
}
