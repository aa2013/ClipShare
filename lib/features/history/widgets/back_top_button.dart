import 'package:clipshare_ui/clipshare_ui.dart';
import 'package:material_ui/material_ui.dart';

/// 列表回到顶部按钮。
///
/// 自行监听滚动控制器，显隐只重建按钮自身，不触发宿主页面重建；
/// 滚动到顶后再回调宿主重置分页数据。
class BackTopButton extends StatefulWidget {
  /// 回到顶部的滚动时长。
  static const _scrollDuration = Duration(milliseconds: 500);

  /// 回到顶部的滚动曲线。
  static const _scrollCurve = Curves.easeInOut;

  /// 滚动位置控制器，由宿主持有并交给列表使用。
  final ScrollController controller;

  /// 滚动超过该距离后显示按钮。
  final double showAfter;

  /// 按钮气泡提示；为空时不显示提示。
  final String? tooltip;

  /// 滚动到顶后的回调，用于重置列表分页数据。
  final Future<void> Function()? onBackToTop;

  const BackTopButton({
    super.key,
    required this.controller,
    this.showAfter = 300,
    this.tooltip,
    this.onBackToTop,
  });

  @override
  State<BackTopButton> createState() => _BackTopButtonState();
}

class _BackTopButtonState extends State<BackTopButton> {
  bool _visible = false;

  /// 防止滚动动画未结束时重复触发。
  bool _scrollingToTop = false;

  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_onScroll);
    _onScroll();
  }

  @override
  void didUpdateWidget(covariant BackTopButton oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller.removeListener(_onScroll);
      widget.controller.addListener(_onScroll);
      _onScroll();
    }
  }

  @override
  void dispose() {
    widget.controller.removeListener(_onScroll);
    super.dispose();
  }

  /// 越过阈值时切换显隐，只重建按钮自身。
  void _onScroll() {
    if (!widget.controller.hasClients) {
      return;
    }
    final next = widget.controller.offset >= widget.showAfter;
    if (next != _visible) {
      setState(() => _visible = next);
    }
  }

  /// 滚动到顶，完成后交给宿主重置分页数据。
  Future<void> _backToTop() async {
    if (_scrollingToTop || !widget.controller.hasClients) {
      return;
    }
    _scrollingToTop = true;
    try {
      await widget.controller.animateTo(
        0,
        duration: BackTopButton._scrollDuration,
        curve: BackTopButton._scrollCurve,
      );
      if (!mounted) {
        return;
      }
      await widget.onBackToTop?.call();
    } finally {
      _scrollingToTop = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final motion = context.cMotion;
    Widget button = FloatingActionButton(
      // 多处列表的 FAB 常驻同一路由，关闭 Hero tag 避免默认 tag 冲突。
      heroTag: null,
      onPressed: _backToTop,
      child: const Icon(Icons.arrow_upward),
    );
    final tooltip = widget.tooltip;
    if (tooltip != null) {
      button = CTooltip(message: tooltip, child: button);
    }
    return IgnorePointer(
      ignoring: !_visible,
      child: AnimatedOpacity(
        opacity: _visible ? 1 : 0,
        duration: motion.microLg,
        curve: motion.ease,
        child: button,
      ),
    );
  }
}
