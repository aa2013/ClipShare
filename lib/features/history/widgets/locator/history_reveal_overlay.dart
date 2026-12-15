import 'dart:ui' as ui;

import 'package:clipshare/features/history/utils/history_wave_painter.dart';
import 'package:clipshare/features/history/widgets/locator/history_reveal_clip.dart';
import 'package:material_ui/material_ui.dart';

/// 圆形涟漪过渡覆盖层：快照遮罩 + 白浪花光边。
class HistoryRevealOverlay extends StatelessWidget {
  /// 旧视图快照；为空时只绘制浪花波纹。
  final ui.Image? snapshot;

  /// 快照是否保留在圆内（反向收缩）；false 时快照覆盖圆外（正向揭示）。
  final bool snapshotInsideCircle;

  /// 涟漪圆心，相对内容区。
  final Offset origin;

  /// 当前动画进度 0..1。
  final double progress;

  /// 是否反向收缩。
  final bool reverse;

  /// 当前主题是否为深色。
  final bool isDark;

  const HistoryRevealOverlay({
    super.key,
    this.snapshot,
    this.snapshotInsideCircle = false,
    required this.origin,
    required this.progress,
    this.reverse = false,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    return Listener(
      behavior: HitTestBehavior.opaque,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final size = Size(constraints.maxWidth, constraints.maxHeight);
          final radius = historyWaveRadius(
            size: size,
            origin: origin,
            progress: progress,
            reverse: reverse,
          );
          final image = snapshot;
          return Stack(
            fit: StackFit.expand,
            children: [
              if (image != null)
                HistoryRevealClip(
                  center: origin,
                  radius: radius,
                  inside: snapshotInsideCircle,
                  child: RawImage(
                    image: image,
                    fit: BoxFit.fill,
                    filterQuality: FilterQuality.low,
                  ),
                ),
              IgnorePointer(
                child: CustomPaint(
                  painter: HistoryWavePainter(
                    center: origin,
                    radius: radius,
                    progress: progress,
                    reverse: reverse,
                    isDark: isDark,
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
