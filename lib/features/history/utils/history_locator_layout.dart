import 'dart:math';

/// 定位态首批加载窗口。
///
/// [newer] 为更新侧（列表上方）条数，[older] 为更早侧（列表下方）条数。
class HistoryLocatorWindow {
  final int newer;
  final int older;

  const HistoryLocatorWindow({
    required this.newer,
    required this.older,
  });
}

/// 按当前列数与目标网格列计算首批加载条数。
///
/// 两侧各以 [baseCount] 为预算：更新侧取与目标列同余的最大值，使目标在定位列表中
/// 仍落在同一列且上方为整行；更早侧在补完目标所在行后按整行收尾，目标位于行尾时
/// 恰好取满预算。
HistoryLocatorWindow historyLocatorInitialWindow({
  required int baseCount,
  required int columns,
  required int targetColumn,
}) {
  final safeColumns = max(1, columns);
  final column = targetColumn % safeColumns;
  final newerRemainder = column;
  final olderRemainder = (safeColumns - 1 - column) % safeColumns;
  final newer = baseCount - ((baseCount - newerRemainder) % safeColumns);
  final older = baseCount - ((baseCount - olderRemainder) % safeColumns);
  return HistoryLocatorWindow(
    newer: max(1, newer),
    older: max(1, older),
  );
}
