import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

/// 计算涟漪圆形边界的当前半径；反向动画由满屏收缩到圆心。
double historyWaveRadius({
  required Size size,
  required Offset origin,
  required double progress,
  required bool reverse,
}) {
  final dx = math.max(origin.dx, size.width - origin.dx);
  final dy = math.max(origin.dy, size.height - origin.dy);
  final maxRadius = math.sqrt(dx * dx + dy * dy);
  final eased = reverse
      ? Curves.easeInOutCubic.transform(progress)
      : Curves.easeOutCubic.transform(progress);
  return reverse ? maxRadius * (1 - eased) : maxRadius * eased;
}

/// 白色浪花光边绘制器：沿圆形边界画白色浪冠、淡青蓝水光拖尾与细碎闪光。
class HistoryWavePainter extends CustomPainter {
  /// 涟漪圆心。
  final Offset center;

  /// 当前圆形边界半径。
  final double radius;

  /// 当前动画进度，用于驱动波光旋向与闪烁相位。
  final double progress;

  /// 是否为反向收缩动画。
  final bool reverse;

  /// 当前主题是否为深色。
  final bool isDark;

  const HistoryWavePainter({
    required this.center,
    required this.radius,
    required this.progress,
    required this.reverse,
    required this.isDark,
  });

  static const int _sparkCount = 30;
  static const double _goldenAngle = 2.399963229728653;

  @override
  void paint(Canvas canvas, Size size) {
    if (radius <= 0.5) {
      return;
    }
    final maxRadius = math.sqrt(
      math.pow(math.max(center.dx, size.width - center.dx), 2) +
          math.pow(math.max(center.dy, size.height - center.dy), 2),
    );
    final edgeStrength = reverse
        ? (radius / maxRadius).clamp(0.0, 1.0)
        : (0.35 + 0.65 * progress).clamp(0.0, 1.0);
    final lakeTint = isDark
        ? const Color(0xFF9BE7FF)
        : const Color(0xFF6EC6FF);
    final white = Colors.white.withValues(alpha: 1.0);

    // 外侧淡青蓝散光与内侧水光拖尾共同构成清澈的水面感。
    final glowWidth = (radius * 0.09).clamp(12.0, 38.0);
    final softGlowPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = glowWidth
      ..color = lakeTint.withValues(alpha: 0.14 * edgeStrength)
      ..maskFilter = MaskFilter.blur(BlurStyle.normal, glowWidth * 0.55);
    canvas.drawCircle(center, radius, softGlowPaint);

    final trailPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 10
      ..color = lakeTint.withValues(alpha: 0.24 * edgeStrength)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 7);
    canvas.drawCircle(center, math.max(0, radius - 4), trailPaint);

    // 次级浅浪回声，略落后于主浪冠，增加波荡层次但不压过内容。
    if (radius > 18) {
      final echoPaint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.3
        ..color = white.withValues(alpha: 0.28 * edgeStrength)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 1.2);
      canvas.drawCircle(center, radius - 15, echoPaint);
    }

    // 白色浪冠外发光与高亮核心。
    final crestGlow = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 6.5
      ..color = white.withValues(alpha: 0.46 * edgeStrength)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3.5);
    canvas.drawCircle(center, radius, crestGlow);

    final ringRect = Rect.fromCircle(center: center, radius: radius);
    final rotation = progress * math.pi * (reverse ? -1.8 : 1.8);
    final sweepShader = SweepGradient(
      colors: [
        white.withValues(alpha: 0.95),
        white.withValues(alpha: 0.42),
        white.withValues(alpha: 0.88),
        lakeTint.withValues(alpha: 0.68),
        white.withValues(alpha: 0.95),
      ],
      stops: const [0.0, 0.25, 0.5, 0.75, 1.0],
      transform: GradientRotation(rotation),
    ).createShader(ringRect);
    final crestCore = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.3
      ..shader = sweepShader;
    canvas.drawCircle(center, radius, crestCore);

    // 沿浪冠散布的细碎闪光，按固定种子分布随进度明灭。
    final twinklePaint = Paint();
    final glintPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    for (var i = 0; i < _sparkCount; i++) {
      final angle = i * _goldenAngle + progress * (reverse ? -0.5 : 0.5);
      final phase = (i * 0.61803398875) % 1.0;
      final twinkle = 0.5 +
          0.5 * math.sin(progress * math.pi * 4 + phase * math.pi * 2);
      final radialOffset = ((i % 5) - 2) * 3.4;
      final ringRadius = radius + radialOffset;
      if (ringRadius <= 1) {
        continue;
      }
      final position = center +
          Offset(math.cos(angle), math.sin(angle)) * ringRadius;
      final sparkSize = 0.7 + (i % 3) * 0.55 + twinkle * 1.15;
      final alpha =
          (0.18 + 0.72 * twinkle) * edgeStrength * (i % 4 == 0 ? 0.9 : 0.62);
      twinklePaint
        ..color = white.withValues(alpha: alpha.clamp(0.0, 0.95))
        ..maskFilter = i % 4 == 0
            ? const MaskFilter.blur(BlurStyle.normal, 2)
            : null;
      canvas.drawCircle(position, sparkSize, twinklePaint);

      // 少量十字星芒，模拟水面闪亮高光。
      if (i % 6 == 0) {
        final glintLength = sparkSize * 2.6;
        glintPaint
          ..strokeWidth = 0.9
          ..color = white.withValues(alpha: (alpha * 0.75).clamp(0.0, 0.9));
        canvas.drawLine(
          position - Offset(glintLength, 0),
          position + Offset(glintLength, 0),
          glintPaint,
        );
        canvas.drawLine(
          position - Offset(0, glintLength),
          position + Offset(0, glintLength),
          glintPaint,
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant HistoryWavePainter oldDelegate) {
    return oldDelegate.center != center ||
        oldDelegate.radius != radius ||
        oldDelegate.progress != progress ||
        oldDelegate.reverse != reverse ||
        oldDelegate.isDark != isDark;
  }
}

/// 在画布上绘制圆形裁剪路径。
Path buildCircleClipPath(Size size, Offset center, double radius) {
  return Path()..addOval(Rect.fromCircle(center: center, radius: radius));
}

/// 构建圆形外部的裁剪路径（全区域减去圆内）。
Path buildOutsideCircleClipPath(Size size, Offset center, double radius) {
  final full = Path()..addRect(Offset.zero & size);
  final circle = ui.Path()..addOval(Rect.fromCircle(center: center, radius: radius));
  return Path.combine(ui.PathOperation.difference, full, circle);
}
