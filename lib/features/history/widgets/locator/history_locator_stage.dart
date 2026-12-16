import 'dart:math';

import 'package:clipshare/core/database/app_database.dart';
import 'package:clipshare/features/history/models/history_locator_state.dart';
import 'package:clipshare/features/history/utils/history_card_layout.dart';
import 'package:clipshare/features/history/widgets/card/history_card.dart';
import 'package:clipshare/features/history/widgets/card/history_card_skeleton.dart';
import 'package:clipshare/features/history/widgets/history_menu.dart';
import 'package:material_ui/material_ui.dart';

/// 正向揭示期间围绕目标卡片排列的定位时间线舞台。
///
/// 目标卡片固定在原屏幕矩形，更新/更早的记录按列表列数沿网格展开；
/// 首批数据未就绪时在对应槽位放置骨架卡。
class HistoryLocatorStage extends StatelessWidget {
  final HistoryLocatorState state;

  /// 目标卡片的期望矩形，相对所在列表视口左上角。
  final Rect targetRect;

  /// 相邻卡片垂直间距。
  final double spacing;

  /// 定位列表列数，舞台网格与真实定位列表保持一致。
  final int columns;

  /// 目标所在网格列下标。
  final int targetColumn;

  const HistoryLocatorStage({
    super.key,
    required this.state,
    required this.targetRect,
    required this.spacing,
    this.columns = 1,
    this.targetColumn = 0,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final contentHeight = constraints.maxHeight;
        final cardWidth = targetRect.width;
        final cardHeight = targetRect.height;
        if (cardWidth <= 0 || cardHeight <= 0) {
          return const SizedBox.shrink();
        }
        final columnCount = max(1, columns);
        final anchorColumn = targetColumn % columnCount;
        final columnGap = columnCount > 1 ? historyCardMultiColumnGap : 0.0;
        final cellWidth = cardWidth + columnGap * 2;
        final stride = cardHeight + spacing;
        double columnLeft(int column) {
          return targetRect.left + (column - anchorColumn) * cellWidth;
        }
        final children = <Widget>[];
        final targetIndex = state.list.indexWhere(
          (item) => item.id == state.targetId,
        );
        if (state.loading) {
          final target = targetIndex < 0 ? null : state.list[targetIndex];
          // 骨架槽位只覆盖目标上下可见区域，避免固定数量的无效迭代。
          final rowsAbove = max(0, (targetRect.top / stride).ceil());
          final rowsBelow = max(
            0,
            ((contentHeight - targetRect.bottom) / stride).ceil(),
          );
          for (var row = -rowsAbove; row <= rowsBelow; row++) {
            final top = targetRect.top + row * stride;
            if (top + cardHeight < 0 || top > contentHeight) {
              continue;
            }
            for (var column = 0; column < columnCount; column++) {
              final offset = row * columnCount + column - anchorColumn;
              final Widget child;
              if (offset == 0 && target != null) {
                child = _buildLockedCard(target, showLocate: true);
              } else {
                child = const HistoryCardSkeleton();
              }
              children.add(
                _positioned(
                  cardWidth,
                  cardHeight,
                  columnLeft(column),
                  top,
                  child,
                ),
              );
            }
          }
          return _frame(children);
        }
        if (targetIndex < 0) {
          return const SizedBox.shrink();
        }
        for (var index = 0; index < state.list.length; index++) {
          final offset = index - targetIndex;
          final shifted = anchorColumn + offset;
          final column = shifted % columnCount;
          final row = (shifted / columnCount).floor();
          final top = targetRect.top + row * stride;
          if (top + cardHeight < 0 || top > contentHeight) {
            continue;
          }
          final item = state.list[index];
          final child = _buildLockedCard(item, showLocate: offset == 0);
          children.add(
            _positioned(
              cardWidth,
              cardHeight,
              columnLeft(column),
              top,
              child,
            ),
          );
        }
        return _frame(children);
      },
    );
  }

  /// 舞台卡片只展示内容，不响应交互。
  Widget _buildLockedCard(History item, {required bool showLocate}) {
    return IgnorePointer(
      child: HistoryCard(
        history: item,
        onMenuSelected: (_) {},
        onLocatePressed: showLocate ? () {} : null,
        menuOptions: const HistoryMenuOptions(),
      ),
    );
  }

  Widget _positioned(
    double width,
    double height,
    double left,
    double top,
    Widget child,
  ) {
    return Positioned(
      left: left,
      top: top,
      width: width,
      height: height,
      child: child,
    );
  }

  Widget _frame(List<Widget> children) {
    return ClipRect(
      child: Stack(
        clipBehavior: Clip.hardEdge,
        children: children,
      ),
    );
  }
}
