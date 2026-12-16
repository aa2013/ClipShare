import 'package:flutter/widgets.dart';

/// 历史卡片锚点信息：相对内容区左上角的圆心与目标卡片矩形。
class HistoryAnchorInfo {
  /// 涟漪圆心（操作按钮、卡片或内容区中心）。
  final Offset origin;

  /// 目标卡片在内容区内的矩形；卡片未渲染时为空。
  final Rect? cardRect;

  const HistoryAnchorInfo({
    required this.origin,
    this.cardRect,
  });
}

/// 历史列表卡片的锚点登记表：按记录 id 提供稳定的卡片与操作按钮 key。
class HistoryCardAnchorRegistry {
  final Map<int, GlobalKey> _cardKeys = {};
  final Map<int, GlobalKey> _actionKeys = {};

  /// 目标卡片外层包装 key。
  GlobalKey cardKey(int id) {
    return _cardKeys.putIfAbsent(id, GlobalKey.new);
  }

  /// 卡片右上角定位/返回按钮 key。
  GlobalKey actionKey(int id) {
    return _actionKeys.putIfAbsent(id, GlobalKey.new);
  }

  /// 清理不再出现的记录 key，避免列表长时间分页后累积。
  void retainIds(Set<int> ids) {
    _cardKeys.removeWhere((id, _) => !ids.contains(id));
    _actionKeys.removeWhere((id, _) => !ids.contains(id));
  }

  /// 计算记录在内容区内的锚点信息。
  ///
  /// 优先取操作按钮中心；按钮未渲染或不在内容区可见范围内时回退到卡片中心，
  /// 卡片也不可见时回退到内容区中心。
  HistoryAnchorInfo? measure(
    int historyId, {
    required GlobalKey boundaryKey,
    Offset? fallbackOrigin,
  }) {
    final boundaryContext = boundaryKey.currentContext;
    final boundaryBox = boundaryContext?.findRenderObject() as RenderBox?;
    if (boundaryBox == null || !boundaryBox.hasSize) {
      return null;
    }
    final originGlobal = boundaryBox.localToGlobal(Offset.zero);
    final contentRect = originGlobal & boundaryBox.size;
    final cardGlobal = _globalRect(cardKey(historyId));
    final actionGlobal = _globalRect(actionKey(historyId));
    final cardRect = cardGlobal == null
        ? null
        : _toLocalRect(cardGlobal, originGlobal);
    Rect? actionRect = actionGlobal == null
        ? null
        : _toLocalRect(actionGlobal, originGlobal);
    Offset? origin;
    if (actionRect != null &&
        _isVisible(actionGlobal!, contentRect)) {
      origin = actionRect.center;
    } else if (cardRect != null &&
        _isVisible(cardGlobal!, contentRect)) {
      origin = cardRect.center;
    } else {
      final fallback = fallbackOrigin ?? Offset(boundaryBox.size.width / 2, boundaryBox.size.height / 2);
      origin = _clampToSize(fallback, boundaryBox.size);
    }
    return HistoryAnchorInfo(origin: origin, cardRect: cardRect);
  }

  /// 读取 key 对应的全局矩形；未挂载或未布局时返回 null。
  Rect? _globalRect(GlobalKey key) {
    final renderObject = key.currentContext?.findRenderObject();
    if (renderObject is! RenderBox || !renderObject.hasSize) {
      return null;
    }
    return renderObject.localToGlobal(Offset.zero) & renderObject.size;
  }

  /// 将全局矩形转换到内容区局部坐标。
  Rect _toLocalRect(Rect globalRect, Offset originGlobal) {
    return globalRect.shift(-originGlobal);
  }

  /// 矩形中心是否落在内容区可见范围内。
  bool _isVisible(Rect globalRect, Rect contentRect) {
    if (globalRect.isEmpty) {
      return false;
    }
    final center = globalRect.center;
    return contentRect.contains(center);
  }

  /// 将回退圆心限制在内容区尺寸范围内。
  Offset _clampToSize(Offset offset, Size size) {
    return Offset(
      offset.dx.clamp(0.0, size.width),
      offset.dy.clamp(0.0, size.height),
    );
  }
}
