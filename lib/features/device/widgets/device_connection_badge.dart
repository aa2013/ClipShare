import 'package:clipshare/shared/extensions/number_extension.dart';
import 'package:flutter/material.dart';

/// 设备"连接中/重连中"实时提示：旋转同步图标 + 文案。
class DeviceConnectionBadge extends StatefulWidget {
  /// 徽标文案
  final String label;

  /// 文案与图标颜色
  final Color color;

  const DeviceConnectionBadge({super.key, required this.label, required this.color});

  @override
  State<DeviceConnectionBadge> createState() => _DeviceConnectionBadgeState();
}

class _DeviceConnectionBadgeState extends State<DeviceConnectionBadge> with SingleTickerProviderStateMixin {
  late final _rotationController = AnimationController(
    vsync: this,
    duration: 3.s,
  )..repeat();

  @override
  void dispose() {
    _rotationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final color = widget.color;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        RotationTransition(
          turns: _rotationController,
          child: Icon(
            Icons.sync,
            size: 12,
            color: color,
          ),
        ),
        const SizedBox(width: 3),
        Flexible(
          child: Text(
            widget.label,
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
