import 'package:clipshare/core/database/tables/device.dart';
import 'package:clipshare/features/device/widgets/device_platform_icon.dart';
import 'package:clipshare/features/file_transfer/widgets/send_compose_widgets.dart';
import 'package:clipshare/l10n/l10n.dart';
import 'package:clipshare/shared/extensions/platform_extension.dart';
import 'package:clipshare_ui/clipshare_ui.dart';
import 'package:material_ui/material_ui.dart';

/// 设备行最小高度，与原型 .pg-send-dev 一致。
const double _deviceRowMinHeight = 40;

/// 设备行平台图标容器边长。
const double _deviceIconBoxSize = 28;

/// 在线设备多选列表：checkbox 行 + 平台图标 + 名称/协议两行，点击整行切换选中态。
class DeviceSelector extends StatelessWidget {
  final List<Device> devices;
  final Set<String> selectedIds;
  final ValueChanged<Device> onToggle;

  /// 设备当前传输协议展示文案；未知协议返回 null。
  final String? Function(Device) protocolLabelOf;

  const DeviceSelector({
    super.key,
    required this.devices,
    required this.selectedIds,
    required this.onToggle,
    required this.protocolLabelOf,
  });

  @override
  Widget build(BuildContext context) {
    final sp = context.cSpacings;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SendSectionHead(text: l10n.sendTo),
        SizedBox(height: sp.sp2),
        Expanded(
          child: devices.isEmpty
              ? CEmpty(
                  text: l10n.noOnlineDevices,
                  padding: EdgeInsets.symmetric(vertical: sp.sp3),
                )
              : ListView.separated(
                  padding: EdgeInsets.zero,
                  itemCount: devices.length,
                  separatorBuilder: (context, index) => SizedBox(height: sp.sp1),
                  itemBuilder: (context, index) => _buildDeviceRow(context, devices[index]),
                ),
        ),
      ],
    );
  }

  /// 单条设备行：未选中/选中都走整行点击，checkbox 只作视觉展示。
  Widget _buildDeviceRow(BuildContext context, Device dev) {
    final colors = context.appColors;
    final sp = context.cSpacings;
    final radii = context.cRadii;
    final selected = selectedIds.contains(dev.guid);
    final foreground = selected ? colors.brandSoftInk : colors.ink;
    final protocolLabel = protocolLabelOf(dev);
    return CRowTile(
      animated: true,
      selected: selected,
      selectedTint: colors.brandSoft,
      hoverTint: colors.stateHover,
      radius: radii.borderMd,
      minHeight: _deviceRowMinHeight,
      padding: EdgeInsets.symmetric(horizontal: sp.sp2, vertical: sp.sp1),
      splashColor: colors.brand.withValues(alpha: 0.12),
      onTap: () => onToggle(dev),
      child: Row(
        children: [
          // checkbox 只作视觉展示，指针事件交由整行承接，避免双触发。
          IgnorePointer(
            child: CCheckbox(
              checked: selected,
              shrinkWrap: true,
            ),
          ),
          SizedBox(width: sp.sp2),
          Container(
            width: _deviceIconBoxSize,
            height: _deviceIconBoxSize,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: colors.surface3,
              borderRadius: radii.borderSm,
            ),
            child: Icon(
              resolveDeviceIcon(PlatformType(dev.type)),
              size: 16,
              color: foreground,
            ),
          ),
          SizedBox(width: sp.sp2),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  dev.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                    height: 1.2,
                    color: foreground,
                  ),
                ),
                if (protocolLabel != null)
                  Text(
                    protocolLabel,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12,
                      height: 1.2,
                      color: selected ? colors.brandSoftInk : colors.muted,
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
