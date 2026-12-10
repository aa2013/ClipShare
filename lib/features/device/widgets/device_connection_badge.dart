import 'package:material_ui/material_ui.dart';

import 'rotating_sync_icon.dart';

/// 设备"连接中/重连中"实时提示：旋转同步图标 + 文案。
class DeviceConnectionBadge extends StatelessWidget {
  /// 徽标文案
  final String label;

  /// 文案与图标颜色
  final Color color;

  const DeviceConnectionBadge({super.key, required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        RotatingSyncIcon(size: 12, color: color),
        const SizedBox(width: 3),
        Flexible(
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: color,
              fontSize: 11,
              height: 1.1,
            ),
          ),
        ),
      ],
    );
  }
}
