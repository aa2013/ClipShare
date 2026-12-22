import 'package:clipshare/core/services/transport/file/enums/file_transfer_state.dart';
import 'package:clipshare/shared/extensions/number_extension.dart';

/// 底栏传输弹层与状态触发中的一条任务快照。
class WideStatusTransfer {
  /// 任务 id，终止操作定位用。
  final String id;

  /// 文件名。
  final String name;

  /// 进度百分比（0~100）。
  final double percent;

  /// 传输速度（字节/秒），仅传输中有意义。
  final double speed;

  /// 任务状态。
  final FileTransferState state;

  /// 非传输中状态文案（等待中/失败/已取消）；传输中为空。
  final String? stateLabel;

  /// 是否可被用户终止。
  final bool cancellable;

  const WideStatusTransfer({
    required this.id,
    required this.name,
    required this.percent,
    required this.state,
    this.speed = 0,
    this.stateLabel,
    this.cancellable = false,
  });

  /// 是否传输中。
  bool get running => state == .transferring;

  /// 是否已完成。
  bool get done => state == .done;

  /// 传输中且速度有效时的速度文案。
  String? get speedText => running && speed > 0 ? '${speed.round().sizeStr}/s' : null;
}
