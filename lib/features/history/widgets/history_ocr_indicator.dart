import 'package:clipshare/core/services/ocr/history_ocr_provider.dart';
import 'package:clipshare/l10n/l10n.dart';
import 'package:clipshare_ui/clipshare_ui.dart';
import 'package:flutter_material_design_icons/flutter_material_design_icons.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// 文字识别进行中指示器：仅在对应记录识别期间显示，以颜色与透明度呼吸表示进度。
///
/// 卡片、预览页、详情抽屉与小屏底部面板统一使用该组件，只占图标位置，不遮挡内容。
class HistoryOcrIndicator extends ConsumerStatefulWidget {
  final int historyId;

  /// 图标尺寸，默认与卡片底部信息行的图标同档。
  final double size;

  const HistoryOcrIndicator({
    super.key,
    required this.historyId,
    this.size = 16,
  });

  @override
  ConsumerState<HistoryOcrIndicator> createState() => _HistoryOcrIndicatorState();
}

class _HistoryOcrIndicatorState extends ConsumerState<HistoryOcrIndicator> with SingleTickerProviderStateMixin {
  /// 呼吸周期：单程时长，往返总时长为其两倍。
  static const _breathDuration = Duration(milliseconds: 900);

  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: _breathDuration,
  )..repeat(reverse: true);

  late final Animation<double> _breath = CurvedAnimation(
    parent: _controller,
    curve: Curves.easeInOut,
  );

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final recognizing = ref.watch(historyOcrProvider.select((ids) => ids.contains(widget.historyId)));
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 180),
      child: recognizing ? _buildBreathingIcon(context) : const SizedBox.shrink(),
    );
  }

  /// 呼吸图标：OCR 图标没有旋转语义，用颜色与透明度在静默色与品牌色之间往返。
  Widget _buildBreathingIcon(BuildContext context) {
    final colors = context.appColors;
    return CTooltip(
      message: l10n.ocrRecognizing,
      child: AnimatedBuilder(
        animation: _breath,
        builder: (context, _) {
          final value = _breath.value;
          return Opacity(
            opacity: 0.45 + value * 0.55,
            child: Icon(
              MdiIcons.ocr,
              size: widget.size,
              color: Color.lerp(colors.muted, colors.brand, value),
            ),
          );
        },
      ),
    );
  }
}
