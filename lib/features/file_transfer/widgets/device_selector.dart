import 'package:clipshare/core/database/tables/device.dart';
import 'package:clipshare/features/device/widgets/device_platform_icon.dart';
import 'package:clipshare/l10n/l10n.dart';
import 'package:clipshare/shared/extensions/platform_extension.dart';
import 'package:clipshare_ui/clipshare_ui.dart';
import 'package:material_ui/material_ui.dart';

/// 在线设备多选列表：展示在线且已配对的设备，点击切换选中态
class DeviceSelector extends StatelessWidget {
  final List<Device> devices;
  final Set<String> selectedIds;
  final ValueChanged<Device> onToggle;

  const DeviceSelector({
    super.key,
    required this.devices,
    required this.selectedIds,
    required this.onToggle,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final radii = context.cRadii;
    return Column(
      mainAxisAlignment: devices.isEmpty ? MainAxisAlignment.center : MainAxisAlignment.start,
      children: [
        Container(
          margin: const EdgeInsets.only(left: 10, bottom: 5),
          child: Row(
            children: [
              const Icon(
                Icons.devices_outlined,
              ),
              const SizedBox(width: 5),
              Text(
                l10n.onlineDevices,
                style: const TextStyle(fontSize: 17),
              ),
            ],
          ),
        ),
        Expanded(
          child: Visibility(
            visible: devices.isNotEmpty,
            replacement: CEmpty(text: l10n.noOnlineDevices),
            child: ListView.builder(
              itemCount: devices.length,
              physics: const AlwaysScrollableScrollPhysics(),
              itemBuilder: (ctx, idx) {
                final dev = devices[idx];
                final selected = selectedIds.contains(dev.guid);
                return Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
                  child: Container(
                    decoration: BoxDecoration(
                      borderRadius: radii.borderLg,
                      border: Border.all(
                        //毛玻璃背景上未选中也需要边框界定
                        color: selected ? colors.brand : colors.ink2.withValues(alpha: 0.35),
                        width: selected ? 3 : 1,
                      ),
                    ),
                    child: CRowTile(
                      radius: radii.borderLg,
                      selected: selected,
                      selectedTint: colors.selectionTint,
                      splashColor: colors.brand.withValues(alpha: 0.12),
                      onTap: () => onToggle(dev),
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                      child: Row(
                        children: [
                          DevicePlatformIcon(
                            platform: PlatformType(dev.type),
                            isConnected: true,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              dev.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          if (selected)
                            Icon(
                              Icons.check_circle,
                              color: colors.brand,
                            ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ),
      ],
    );
  }
}
