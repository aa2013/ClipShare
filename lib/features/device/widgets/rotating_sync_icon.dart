import 'package:material_ui/material_ui.dart';

/// 连接中/重连中提示用的旋转同步图标。
///
/// 卡片徽标与详情抽屉共用，保证两处旋转节奏一致。
class RotatingSyncIcon extends StatefulWidget {
  /// 旋转一圈的周期。
  static const period = Duration(seconds: 3);

  /// 图标，默认使用同步图标。
  final IconData icon;

  /// 图标尺寸；为空时取 IconTheme 尺寸。
  final double? size;

  /// 图标颜色；为空时取 IconTheme 颜色。
  final Color? color;

  const RotatingSyncIcon({super.key, this.icon = Icons.sync, this.size, this.color});

  @override
  State<RotatingSyncIcon> createState() => _RotatingSyncIconState();
}

class _RotatingSyncIconState extends State<RotatingSyncIcon> with SingleTickerProviderStateMixin {
  late final _rotationController = AnimationController(
    vsync: this,
    duration: RotatingSyncIcon.period,
  )..repeat();

  @override
  void dispose() {
    _rotationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return RotationTransition(
      turns: _rotationController,
      // 小尺寸图标旋转时按最近邻采样会出现像素级抖动，改用线性采样平滑。
      filterQuality: FilterQuality.medium,
      child: Icon(
        widget.icon,
        size: widget.size,
        color: widget.color,
      ),
    );
  }
}
