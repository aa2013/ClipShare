import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

/// 圆心到画布最远角的距离，即圆形边界可达的最大半径。
double historyRevealMaxRadius(Size size, Offset center) {
  final dx = math.max(center.dx, size.width - center.dx);
  final dy = math.max(center.dy, size.height - center.dy);
  return math.sqrt(dx * dx + dy * dy);
}

/// 计算圆形揭示边界的当前半径；反向动画由满屏收缩到圆心。
double historyRevealRadius({
  required Size size,
  required Offset origin,
  required double progress,
  required bool reverse,
}) {
  final maxRadius = historyRevealMaxRadius(size, origin);
  final eased = reverse
      ? Curves.easeInOutCubic.transform(progress)
      : Curves.easeOutCubic.transform(progress);
  return reverse ? maxRadius * (1 - eased) : maxRadius * eased;
}

/// 构建圆内区域的裁剪路径。
Path buildCircleClipPath(Offset center, double radius) {
  return Path()..addOval(Rect.fromCircle(center: center, radius: radius));
}

/// 构建圆形外部的裁剪路径（全区域减去圆内）。
Path buildOutsideCircleClipPath(Size size, Offset center, double radius) {
  final full = Path()..addRect(Offset.zero & size);
  final circle = ui.Path()..addOval(Rect.fromCircle(center: center, radius: radius));
  return Path.combine(ui.PathOperation.difference, full, circle);
}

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
                ? historyRevealRadius(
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
      return buildCircleClipPath(center, radius);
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
