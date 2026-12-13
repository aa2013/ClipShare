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

  @override
  Widget build(BuildContext context) {
    const fabSize = ExpandableFabSize.regular;
    final children = <Widget>[
      AnimatedPositioned(
        right: 15,
        bottom: (selectMode ? 85 : 15) + bottomOffset,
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
          margin: EdgeInsets.only(bottom: bottomOffset),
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
