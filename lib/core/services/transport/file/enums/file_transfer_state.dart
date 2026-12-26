import 'package:clipshare/l10n/l10n.dart';

/// 单文件传输任务状态
enum FileTransferState {
  /// 排队等待发送
  pending,

  /// 发送前计算源文件摘要
  hashing,

  /// 传输中
  transferring,

  /// 接收落盘后校验文件完整性
  verifying,

  /// 传输完成
  done,

  /// 已被用户终止
  canceled,

  /// 传输失败
  error,

  /// 落盘文件与发送端摘要不一致，文件已丢弃
  corrupted;

  /// 已结束（完成、取消、失败或损坏），状态不再推进
  bool get settled => this == .done || this == .canceled || this == .error || this == .corrupted;

  /// 失败收口（传输失败或文件损坏）
  bool get failed => this == .error || this == .corrupted;

  /// 展示排序权重：进行中优先，其后为排队与各项失败，完成项沉底
  int get sortWeight {
    return switch (this) {
      .transferring => 0,
      .hashing => 1,
      .verifying => 2,
      .pending => 3,
      .error => 4,
      .corrupted => 5,
      .canceled => 6,
      .done => 7,
    };
  }

  /// 固定状态文案（等待、计算摘要、校验、已取消、失败、文件损坏）；
  /// 传输中与已完成返回 null，由调用方展示速度或完成态
  String? get stateLabel {
    return switch (this) {
      .pending => l10n.waitingTransfer,
      .hashing => l10n.transferCalculating,
      .verifying => l10n.transferVerifying,
      .canceled => l10n.transferCanceled,
      .error => l10n.failed,
      .corrupted => l10n.transferCorrupted,
      .transferring || .done => null,
    };
  }
}
