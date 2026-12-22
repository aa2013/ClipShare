import 'package:clipshare/features/device/widgets/device_platform_icon.dart';
import 'package:clipshare_ui/clipshare_ui.dart';
import 'package:material_ui/material_ui.dart';

import 'wide_status_device.dart';

/// 弹层中的单条在线设备：平台图标 + 名称/协议两行。
class WideStatusDeviceRow extends StatelessWidget {
  /// 清单行图标容器边长。
  static const double _iconBoxSize = 24;

  final WideStatusDevice device;

  /// 行内边距；默认左右留白供弹层列表使用，底部面板等宿主可传零边距自行控制。
  final EdgeInsetsGeometry? padding;

  /// 行尾附加内容，例如同步进度状态。
  final Widget? trailing;

  const WideStatusDeviceRow({
    super.key,
    required this.device,
    this.padding,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final sp = context.cSpacings;
    final radii = context.cRadii;
    final icon = devicePlatformIconData[device.platform] ?? Icons.devices_other_outlined;
    final rowPadding = padding ?? EdgeInsets.symmetric(horizontal: sp.sp2, vertical: sp.sp1);
    return Padding(
      padding: rowPadding,
      child: Row(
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
              icon,
              size: 14,
              color: colors.ink,
            ),
          ),
          SizedBox(width: sp.sp2),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  device.name,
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
                  device.protocol.label,
                  style: TextStyle(
                    fontSize: 11,
                    height: 1.2,
                    color: colors.muted,
                  ),
                ),
              ],
            ),
          ),
          if (trailing != null) ...[
            SizedBox(width: sp.sp2),
            trailing!,
          ],
        ],
      ),
    );
  }
}
