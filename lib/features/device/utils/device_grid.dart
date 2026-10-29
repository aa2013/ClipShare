/// 设备卡片网格的最小列宽。
const deviceCardMinWidth = 240.0;

/// 设备卡片网格的列间距。
const deviceCardGridGap = 12.0;

/// 按可用宽度计算设备卡片网格的列数。
///
/// 以 [deviceCardMinWidth] 为最小卡宽、[deviceCardGridGap] 为列间距，
/// 宽度不足一列时保持 1 列，避免窄屏出现 0 列。
int resolveDeviceGridColumns(double width) {
  if (!width.isFinite || width <= 0) {
    return 1;
  }
  final count = ((width + deviceCardGridGap) / (deviceCardMinWidth + deviceCardGridGap)).floor();
  return count < 1 ? 1 : count;
}
