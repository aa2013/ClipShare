import 'package:clipshare/features/history/utils/history_wave_painter.dart';
import 'package:material_ui/material_ui.dart';

/// 圆形涟漪裁剪：把子树限制在圆内或圆外；[enabled] 为 false 时保留整块内容。
class HistoryRevealClip extends StatelessWidget {
  final Offset center;
  final double radius;
  final bool inside;
  final bool enabled;
  final Widget child;

  const HistoryRevealClip({
    super.key,
    required this.center,
    required this.radius,
    required this.inside,
    required this.child,
    this.enabled = true,
  });

  @override
  Widget build(BuildContext context) {
    return ClipPath(
      clipBehavior: enabled ? Clip.antiAlias : Clip.none,
      clipper: _HistoryRevealClipper(
        center: center,
        radius: radius,
        inside: inside,
        enabled: enabled,
      ),
      child: child,
    );
  }
}

/// 随涟漪动画进度更新裁剪半径的揭示层包装。
///
/// 始终保留裁剪节点与子树结构，避免揭示开始或结束时下层列表被重建。
class HistoryRevealProgressClip extends StatelessWidget {
  final Animation<double> animation;
  final Offset center;
  final bool inside;
  final bool reverse;
  final bool enabled;
  final Widget child;

  const HistoryRevealProgressClip({
    super.key,
    required this.animation,
    required this.center,
    required this.inside,
    required this.reverse,
    required this.enabled,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final size = Size(constraints.maxWidth, constraints.maxHeight);
        return AnimatedBuilder(
          animation: animation,
          child: child,
          builder: (context, child) {
            final radius = enabled
                ? historyWaveRadius(
                    size: size,
                    origin: center,
                    progress: animation.value,
                    reverse: reverse,
                  )
                : 0.0;
            return HistoryRevealClip(
              center: center,
              radius: radius,
              inside: inside,
              enabled: enabled,
              child: child!,
            );
          },
        );
      },
    );
  }
}

/// 圆形内/外裁剪器；未启用时保留整块区域。
class _HistoryRevealClipper extends CustomClipper<Path> {
  final Offset center;
  final double radius;
  final bool inside;
  final bool enabled;

  _HistoryRevealClipper({
    required this.center,
    required this.radius,
    required this.inside,
    required this.enabled,
  });

  @override
  Path getClip(Size size) {
    if (!enabled) {
      return Path()..addRect(Offset.zero & size);
    }
    if (inside) {
      return buildCircleClipPath(size, center, radius);
    }
    return buildOutsideCircleClipPath(size, center, radius);
  }

  @override
  bool shouldReclip(covariant _HistoryRevealClipper oldClipper) {
    return oldClipper.center != center ||
        oldClipper.radius != radius ||
        oldClipper.inside != inside ||
        oldClipper.enabled != enabled;
  }
}
