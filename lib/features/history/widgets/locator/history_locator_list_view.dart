import 'dart:async';
import 'dart:math';

import 'package:clipshare/core/database/tables/history.dart';
import 'package:clipshare/features/history/models/history_locator_state.dart';
import 'package:clipshare/features/history/utils/history_card_anchor_registry.dart';
import 'package:clipshare/features/history/utils/history_card_layout.dart';
import 'package:clipshare/features/history/widgets/history_list_view.dart';
import 'package:clipshare/features/history/widgets/history_multi_selection_controller.dart';
import 'package:clipshare/shared/extensions/context_extension.dart';
import 'package:clipshare_ui/clipshare_ui.dart';
import 'package:material_ui/material_ui.dart';

/// 定位态历史列表：复用常规列表能力，支持原始时间线两端分页并保持目标原位置。
class HistoryLocatorListView extends StatefulWidget {
  final HistoryLocatorState state;
  final HistoryMultiSelectionController selectionController;
  final HistoryCardAnchorRegistry anchorRegistry;

  /// 目标卡片期望停留的内容区矩形；仅纵向通过滚动位置对齐，横向由列分配决定。
  final Rect? alignTargetRect;

  /// 内容区边界 key，供锚点测量定位列表内的目标卡片。
  final GlobalKey? contentBoundaryKey;

  /// 目标卡片完成原位对齐后触发一次；无法对齐时也会在边界或重试耗尽后触发。
  final VoidCallback? onAligned;
  final bool grid;
  final EdgeInsets padding;
  final double? itemSpacing;
  final double? fabBottomOffset;
  final bool interactionLocked;
  final bool showReturnAction;
  final int? highlightedHistoryId;
  final ValueChanged<History> onReturnActionRequested;
  final VoidCallback onReturnToSearchRequested;
  final Future<void> Function() onLoadNewer;
  final Future<void> Function() onLoadOlder;

  /// 多选导出入口，与常规列表复用同一导出流程类型。
  final Future Function(FutureOr<List<History>> Function(int lastId) loadDataFunc)? onExport;

  const HistoryLocatorListView({
    super.key,
    required this.state,
    required this.selectionController,
    required this.anchorRegistry,
    required this.grid,
    required this.padding,
    required this.onReturnActionRequested,
    required this.onReturnToSearchRequested,
    required this.onLoadNewer,
    required this.onLoadOlder,
    this.alignTargetRect,
    this.contentBoundaryKey,
    this.onAligned,
    this.itemSpacing,
    this.fabBottomOffset,
    this.interactionLocked = false,
    this.showReturnAction = false,
    this.highlightedHistoryId,
    this.onExport,
  });

  @override
  State<HistoryLocatorListView> createState() => _HistoryLocatorListViewState();
}

class _HistoryLocatorListViewState extends State<HistoryLocatorListView> {
  /// 滚动到列表两端附近时触发对应方向分页的阈值。
  static const double _loadEdgeThreshold = 80.0;

  /// 首帧对齐的最大跨帧尝试次数，覆盖目标卡片尚未构建时的渐进校正。
  static const int _maxAlignAttempts = 12;

  /// 定位列表是围绕目标截取的固定窗口，没有可整体重拉的数据源；下拉刷新保留手势但不做事。
  static Future<void> _noopRefresh() async {}

  ScrollController? _controller;
  var _readyForLoad = false;
  var _aligned = false;
  var _alignAttempts = 0;
  var _alignColumns = 1;
  var _alignStride = 0.0;
  var _loadingNewer = false;
  var _loadingOlder = false;

  @override
  void dispose() {
    final controller = _controller;
    if (controller != null) {
      controller.removeListener(_onScroll);
      controller.dispose();
    }
    super.dispose();
  }

  /// 解析当前列表垂直卡片间距，与 ClipListView 的内部取值保持一致。
  double _resolveSpacing(BuildContext context, bool compact) {
    return widget.itemSpacing ?? (compact ? context.cSpacings.sp2 : context.cSpacings.sp3);
  }

  /// 解析当前列表列数，与 ClipListView 的内部取值保持一致。
  int _resolveColumns(BuildContext context, double maxWidth) {
    return historyGridColumnCount(
      compact: context.isCompactScreen,
      grid: widget.grid,
      maxWidth: maxWidth,
    );
  }

  /// 按统一高度模型估算初始偏移，使目标卡片进入构建范围以便实测校正。
  ///
  /// 目标在视口内居中仅作为构建兜底，真实位置由 [_attemptAlign] 按实测校正。
  double _estimateBootstrapOffset(
    BuildContext context,
    BoxConstraints constraints,
  ) {
    final state = widget.state;
    final targetIndex = state.targetIndex;
    if (targetIndex < 0) {
      return 0;
    }
    final compact = context.isCompactScreen;
    final spacing = _resolveSpacing(context, compact);
    final columns = _alignColumns;
    final resolvedPadding = widget.padding.resolve(Directionality.of(context));
    final cardHeight = historyTextCardHeight(context);
    final rowStride = cardHeight + spacing;
    final targetRow = targetIndex ~/ columns;
    final totalRows = (state.list.length / columns).ceil();
    final contentHeight = resolvedPadding.top +
        totalRows * rowStride -
        spacing +
        resolvedPadding.bottom;
    final maxScroll = max(0.0, contentHeight - constraints.maxHeight);
    final targetTop = resolvedPadding.top + targetRow * rowStride;
    final centered = targetTop - (constraints.maxHeight - cardHeight) / 2;
    return centered.clamp(0.0, maxScroll);
  }

  /// 跳到校正后的偏移并等待下一帧布局后重新实测。
  void _correctOffset(ScrollController controller, double delta) {
    if (delta.abs() < 0.5) {
      _markAligned();
      return;
    }
    if (!controller.hasClients) {
      _markAligned();
      return;
    }
    _alignAttempts++;
    if (_alignAttempts > _maxAlignAttempts) {
      _markAligned();
      return;
    }
    final position = controller.position;
    final nextOffset = (controller.offset + delta)
        .clamp(position.minScrollExtent, position.maxScrollExtent)
        .toDouble();
    if ((nextOffset - controller.offset).abs() < 0.5) {
      _markAligned();
      return;
    }
    controller.jumpTo(nextOffset);
    _scheduleAlign(controller);
  }

  /// 目标暂未构建时继续等待下一帧，达到上限后结束对齐流程。
  void _retryAlign(ScrollController controller) {
    _alignAttempts++;
    if (_alignAttempts > _maxAlignAttempts) {
      _markAligned();
      return;
    }
    _scheduleAlign(controller);
  }

  /// 安排下一帧布局完成后执行一次对齐测量。
  void _scheduleAlign(ScrollController controller) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || _controller != controller) {
        return;
      }
      _attemptAlign(controller);
    });
    WidgetsBinding.instance.scheduleFrame();
  }

  /// 对齐所需的三项输入：目标期望矩形、内容区边界与目标记录；任一缺失时为空。
  ({Rect alignRect, GlobalKey boundaryKey, int targetId})? _alignInputs() {
    final alignRect = widget.alignTargetRect;
    final boundaryKey = widget.contentBoundaryKey;
    final targetId = widget.state.targetId;
    if (alignRect == null || boundaryKey == null || targetId == null) {
      return null;
    }
    return (alignRect: alignRect, boundaryKey: boundaryKey, targetId: targetId);
  }

  /// 按实测目标卡片矩形校正滚动偏移；目标未构建时用最近已构建卡片估算偏差。
  void _attemptAlign(ScrollController controller) {
    if (_aligned || !mounted || _controller != controller) {
      return;
    }
    final inputs = _alignInputs();
    if (inputs == null) {
      _markAligned();
      return;
    }
    final boundaryKey = inputs.boundaryKey;
    final targetId = inputs.targetId;
    final targetAnchor = widget.anchorRegistry.measure(targetId, boundaryKey: boundaryKey);
    final targetRect = targetAnchor?.cardRect;
    if (targetRect != null) {
      _correctOffset(controller, targetRect.top - inputs.alignRect.top);
      return;
    }
    final list = widget.state.list;
    final targetIndex = widget.state.targetIndex;
    if (targetIndex >= 0) {
      final columns = max(1, _alignColumns);
      final targetColumn = targetIndex % columns;
      int? nearestDistance;
      double? correction;
      for (var index = 0; index < list.length; index++) {
        if (index == targetIndex) {
          continue;
        }
        final distance = (index - targetIndex).abs();
        if (nearestDistance != null && distance >= nearestDistance) {
          continue;
        }
        final anchor = widget.anchorRegistry.measure(list[index].id, boundaryKey: boundaryKey);
        final cardRect = anchor?.cardRect;
        if (cardRect == null) {
          continue;
        }
        final offset = index - targetIndex;
        final shifted = targetColumn + offset;
        final row = (shifted / columns).floor();
        final predictedTop = inputs.alignRect.top + row * _alignStride;
        nearestDistance = distance;
        correction = cardRect.top - predictedTop;
      }
      if (correction != null && correction.abs() >= 0.5) {
        _correctOffset(controller, correction);
        return;
      }
    }
    _retryAlign(controller);
  }

  /// 标记对齐结束并通知宿主读取目标最终位置。
  void _markAligned() {
    if (_aligned) {
      return;
    }
    _aligned = true;
    _readyForLoad = true;
    widget.onAligned?.call();
  }

  /// 根据滚动位置在触顶时加载更新记录、触底时加载更早记录。
  void _onScroll() {
    final controller = _controller;
    if (!_readyForLoad || controller == null || !controller.hasClients) {
      return;
    }
    final position = controller.position;
    final pixels = position.pixels;
    final maxScroll = position.maxScrollExtent;
    if (pixels <= _loadEdgeThreshold && widget.state.hasNewer && !_loadingNewer) {
      _loadingNewer = true;
      unawaited(
        widget.onLoadNewer().whenComplete(() {
          _loadingNewer = false;
        }),
      );
    }
    if (pixels >= maxScroll - _loadEdgeThreshold && widget.state.hasOlder && !_loadingOlder) {
      _loadingOlder = true;
      unawaited(
        widget.onLoadOlder().whenComplete(() {
          _loadingOlder = false;
        }),
      );
    }
  }

  void _bindController(BuildContext context, BoxConstraints constraints) {
    final compact = context.isCompactScreen;
    _alignColumns = max(1, _resolveColumns(context, constraints.maxWidth));
    _alignStride = historyTextCardHeight(context) + _resolveSpacing(context, compact);
    final initialOffset = _estimateBootstrapOffset(context, constraints);
    final controller = ScrollController();
    controller.addListener(_onScroll);
    _controller = controller;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || _controller != controller) {
        return;
      }
      var jumped = false;
      if (initialOffset.abs() >= 0.5 && controller.hasClients) {
        final position = controller.position;
        final targetOffset = initialOffset
            .clamp(position.minScrollExtent, position.maxScrollExtent)
            .toDouble();
        if ((targetOffset - controller.offset).abs() >= 0.5) {
          controller.jumpTo(targetOffset);
          jumped = true;
        }
      }
      if (_alignInputs() == null) {
        _markAligned();
        return;
      }
      if (jumped) {
        _scheduleAlign(controller);
      } else {
        _attemptAlign(controller);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        if (_controller == null) {
          _bindController(context, constraints);
        }
        return ClipListView(
          list: widget.state.list,
          selectionController: widget.selectionController,
          grid: widget.grid,
          padding: widget.padding,
          controller: _controller,
          fabBottomOffset: widget.fabBottomOffset,
          itemSpacing: widget.itemSpacing,
          onLoadMoreData: widget.onLoadOlder,
          onRefresh: _noopRefresh,
          onExport: widget.onExport,
          showLocateAction: false,
          showReturnToSearch: true,
          returnActionHistoryId: widget.showReturnAction ? widget.state.targetId : null,
          highlightedHistoryId: widget.highlightedHistoryId,
          onReturnToSearchRequested: widget.onReturnToSearchRequested,
          onReturnActionRequested: widget.onReturnActionRequested,
          anchorRegistry: widget.anchorRegistry,
          interactionLocked: widget.interactionLocked,
        );
      },
    );
  }
}
