import 'dart:ui' as ui;

import 'package:clipshare/features/history/widgets/locator/history_reveal_clip.dart';
import 'package:material_ui/material_ui.dart';

/// 圆形涟漪过渡覆盖层：仅保留快照与圆形裁剪。
class HistoryRevealOverlay extends StatelessWidget {
  /// 旧视图快照；为空时不绘制内容。
  final ui.Image? snapshot;

  /// 快照是否保留在圆内（反向收缩）；false 时快照覆盖圆外（正向揭示）。
  final bool snapshotInsideCircle;

  /// 涟漪圆心，相对内容区。
  final Offset origin;

  /// 当前动画进度 0..1。
  final double progress;

  /// 是否反向收缩。
  final bool reverse;

  const HistoryRevealOverlay({
    super.key,
    this.snapshot,
    this.snapshotInsideCircle = false,
    required this.origin,
    required this.progress,
    this.reverse = false,
  });

  @override
  Widget build(BuildContext context) {
    return Listener(
      behavior: HitTestBehavior.opaque,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final size = Size(constraints.maxWidth, constraints.maxHeight);
          final radius = historyRevealRadius(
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
            ],
          );
        },
      ),
    );
  }
}
