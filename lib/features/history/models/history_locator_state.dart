import 'package:clipshare/core/database/tables/history.dart';

/// 历史定位态状态：目标记录与按原始时间线排序的已加载记录。
class HistoryLocatorState {
  /// 是否处于定位态。
  final bool active;

  /// 定位层是否已提交展示（小屏 AppBar 等外壳据此切换定位态头部）。
  final bool presented;

  /// 是否正在加载目标记录周围的首批记录。
  final bool loading;

  /// 定位目标记录 id；目标被删除后仍保留，便于定位态继续展示相邻记录。
  final int? targetId;

  /// 已加载记录，始终按 id 降序排列，不按置顶排序。
  final List<History> list;

  /// 是否还可能存在更新（id 更大）的记录。
  final bool hasNewer;

  /// 是否还可能存在更早（id 更小）的记录。
  final bool hasOlder;

  const HistoryLocatorState({
    this.active = false,
    this.presented = false,
    this.loading = false,
    this.targetId,
    this.list = const [],
    this.hasNewer = false,
    this.hasOlder = false,
  });

  /// 首批数据是否已结束加载；失败也视为结束，避免过渡动画无限等待。
  bool get initialLoadCompleted => active && !loading;

  /// 目标记录在列表中的下标；目标为空或不在列表中时为 -1。
  int get targetIndex => list.indexWhere((item) => item.id == targetId);

  /// 列表中的目标记录；已被删除或尚未加载时为空。
  History? get target {
    final index = targetIndex;
    return index < 0 ? null : list[index];
  }

  /// 目标记录是否仍在列表中。
  bool get hasTarget => target != null;

  HistoryLocatorState copyWith({
    bool? active,
    bool? presented,
    bool? loading,
    int? targetId,
    List<History>? list,
    bool? hasNewer,
    bool? hasOlder,
  }) {
    return HistoryLocatorState(
      active: active ?? this.active,
      presented: presented ?? this.presented,
      loading: loading ?? this.loading,
      targetId: targetId ?? this.targetId,
      list: list ?? this.list,
      hasNewer: hasNewer ?? this.hasNewer,
      hasOlder: hasOlder ?? this.hasOlder,
    );
  }
}
