import 'dart:math';

import 'package:clipshare_ui/clipshare_ui.dart';
import 'package:flutter/widgets.dart';

/// 多列布局下相邻卡片的水平间距。
const double historyCardMultiColumnGap = 2.0;

/// 文本卡片的桌面基准高度上限。
const double historyTextCardBaseMaxHeight = 120.0;

/// 文本卡片的最小高度。
const double historyTextCardMinHeight = 80.0;

/// 桌面紧凑规格的图标按钮尺寸，用于换算触控平台的头部增量。
const double historyCompactIconButtonSize = 28.0;

/// 历史列表文本列的最小列宽。
const double historyTextColumnMinWidth = 240.0;

/// 当前平台文本卡片槽位的固定高度上限。
double historyTextCardHeight(BuildContext context) {
  final controls = context.cControls;
  return historyTextCardBaseMaxHeight +
      (controls.iconButtonSm - historyCompactIconButtonSize);
}

/// 历史列表的列数计算。
int historyGridColumnCount({
  required bool compact,
  required bool grid,
  required double maxWidth,
}) {
  if (compact || !grid) {
    return 1;
  }
  return max(2, maxWidth ~/ historyTextColumnMinWidth);
}
