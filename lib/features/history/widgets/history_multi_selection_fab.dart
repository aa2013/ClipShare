import 'dart:math' as math;

import 'package:clipshare/features/history/widgets/back_top_button.dart';
import 'package:clipshare/l10n/l10n.dart';
import 'package:clipshare/shared/extensions/number_extension.dart';
import 'package:clipshare_ui/clipshare_ui.dart';
import 'package:flutter_expandable_fab/flutter_expandable_fab.dart';
import 'package:material_ui/material_ui.dart';

/// 多选浮动按钮动作定义。
///
/// 使用可空回调表示动作禁用态，保持主窗体与历史弹窗的可用性提示一致。
class HistoryMultiSelectionFabAction {
  final VoidCallback? onPressed;
  final String tooltip;
  final Widget child;

  const HistoryMultiSelectionFabAction({
    required this.onPressed,
    required this.tooltip,
    required this.child,
  });
}

/// 多选模式通用 FAB。
///
/// 统一渲染回到顶部按钮以及扇形动作区，
/// 让不同列表只关心自身动作与滚动回调。
class HistoryMultiSelectionFab extends StatelessWidget {
  final bool selectMode;
  final double distance;

  /// 回到顶部按钮监听的滚动控制器，与列表共用。
  final ScrollController scrollController;

  /// 滚动到顶后的回调，用于重置分页数据。
  final Future<void> Function()? onBackToTop;

  final List<HistoryMultiSelectionFabAction> actions;

  /// 底部额外抬升距离，用于给小屏悬浮导航等覆盖层让位。
  final double bottomOffset;

  const HistoryMultiSelectionFab({
    super.key,
    required this.selectMode,
    required this.distance,
    required this.scrollController,
    required this.actions,
    this.onBackToTop,
    this.bottomOffset = 0,
  });

  /// 悬浮按钮与屏幕边缘的基础间距，与 ExpandableFab 内置的 kFloatingActionButtonMargin 保持一致。
  static const _fabMargin = 16.0;

  /// ExpandableFabSize.regular 对应的按钮边长。
  static const _fabSize = 56.0;

  /// 多选模式下回到顶部按钮与菜单按钮之间的垂直间距。
  static const _selectModeGap = 13.0;

  @override
  Widget build(BuildContext context) {
    const fabSize = ExpandableFabSize.regular;
    // Scaffold 会移除 FAB 子树四边的系统 padding，这里从当前窗口视图读取安全区与键盘高度。
    final viewMedia = MediaQueryData.fromView(View.of(context));
    // ExpandableFab 会在 margin 之外自行叠加系统底部安全区，键盘弹出时改按键盘高度叠加。
    final viewInsets = viewMedia.viewInsets;
    final expandableFabInset = viewInsets.bottom > 0
        ? viewInsets.bottom
        : viewMedia.viewPadding.bottom;
    // 按钮实际距屏幕底边的抬升量：既覆盖调用方给的底部让位，也不少于系统占用的底部空间。
    final bottomLift = math.max(bottomOffset, expandableFabInset);
    // margin 只补 ExpandableFab 自身叠加后仍不足的部分，避免安全区被重复计算。
    final fabBottomMargin = math.max(0.0, bottomOffset - expandableFabInset);
    final fabRight = _fabMargin + viewMedia.padding.right;
    final backTopBottom =
        (selectMode ? _fabMargin + _fabSize + _selectModeGap : _fabMargin) + bottomLift;
    final children = <Widget>[
      AnimatedPositioned(
        right: fabRight,
        bottom: backTopBottom,
        duration: 300.ms,
        child: BackTopButton(
          controller: scrollController,
          tooltip: l10n.backToTop,
          onBackToTop: onBackToTop,
        ),
      ),
      Visibility(
        visible: selectMode,
        child: ExpandableFab(
          distance: distance,
          type: ExpandableFabType.fan,
          margin: EdgeInsets.only(bottom: fabBottomMargin),
          overlayStyle: const ExpandableFabOverlayStyle(blur: 8),
          openButtonBuilder: _withTooltip(
            RotateFloatingActionButtonBuilder(
              fabSize: fabSize,
              // 同路由内 FAB 共存，关闭 Hero tag 避免默认 tag 冲突。
              heroTag: null,
              child: const Icon(Icons.menu),
            ),
            l10n.multiSelect,
          ),
          closeButtonBuilder: _withTooltip(
            DefaultFloatingActionButtonBuilder(
              fabSize: fabSize,
              heroTag: null,
              child: const Icon(Icons.close),
            ),
            l10n.close,
          ),
          children: [
            for (final action in actions) _buildActionButton(context, action),
          ],
        ),
      ),
    ];
    return SizedBox.expand(
      child: Stack(children: children),
    );
  }

  /// 给包内置按钮外层套气泡提示，悬停整个按钮都能触发。
  FloatingActionButtonBuilder _withTooltip(
    FloatingActionButtonBuilder inner,
    String message,
  ) {
    return FloatingActionButtonBuilder(
      size: inner.size,
      builder: (context, onPressed, progress) => CTooltip(
        message: message,
        child: inner.builder(context, onPressed, progress),
      ),
    );
  }

  /// 未选中集时动作钮整钮降透明。
  static const _disabledOpacity = 0.4;

  /// 未选中集的动作钮降透明，保持各页面多选操作的视觉反馈一致。
  Widget _buildActionButton(
    BuildContext context,
    HistoryMultiSelectionFabAction action,
  ) {
    final enabled = action.onPressed != null;
    return CTooltip(
      message: action.tooltip,
      child: AnimatedOpacity(
        opacity: enabled ? 1 : _disabledOpacity,
        duration: context.cMotion.micro,
        curve: context.cMotion.ease,
        child: FloatingActionButton(
          heroTag: null,
          onPressed: action.onPressed,
          child: action.child,
        ),
      ),
    );
  }
}
