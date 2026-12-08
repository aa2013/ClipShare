/// 底栏传输弹层中的一条任务快照。
class WideStatusTransfer {
  /// 任务 id，终止操作定位用。
  final String id;

  /// 文件名。
  final String name;

  /// 进度百分比（0~100）。
  final double percent;

  /// 传输中速度文案；非传输中为空。
  final String? speedText;

  /// 非传输中状态文案（等待中/失败/已取消）；传输中为空。
  final String? stateLabel;

  /// 是否可被用户终止。
  final bool cancellable;

  const WideStatusTransfer({
    required this.id,
    required this.name,
    required this.percent,
    this.speedText,
    this.stateLabel,
    this.cancellable = false,
  });
}
