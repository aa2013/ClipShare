import 'dart:async';

import 'package:clipshare/shared/widgets/loading/loading.dart';

/// 单次恢复任务的落库进度跟踪器。
///
/// 业务落库回调可能早于调用方拿到 rid 执行登记，因此单独记录提前完成的 rid；
/// 只有全部条目投递结束且待落库集合为空时才完成，空批次同样立即完成。
class RestoreProgressTracker {
  RestoreProgressTracker(this.controller);

  final LoadingProgressController controller;

  final Completer<void> _completer = Completer<void>();
  final Set<int> _pendingIds = {};
  final Set<int> _earlyDoneIds = {};
  var _scheduledCount = 0;
  var _finishedCount = 0;
  var _schedulingFinished = false;

  /// 恢复全部落库完成时完成的 Future。
  Future<void> get done => _completer.future;

  /// 登记一条返回跟踪 id 的恢复任务。
  void register(int rid) {
    _scheduledCount++;
    controller.total = _scheduledCount;
    if (!_earlyDoneIds.remove(rid)) {
      _pendingIds.add(rid);
    }
    _completeIfReady();
  }

  /// 业务处理器回调单条恢复结束。
  void onDone(int rid) {
    _finishedCount++;
    controller.value = _finishedCount;
    if (!_pendingIds.remove(rid)) {
      _earlyDoneIds.add(rid);
    }
    _completeIfReady();
  }

  /// 标记备份包条目已全部投递完成；若没有待落库任务则立即完成。
  void finishScheduling() {
    _schedulingFinished = true;
    _completeIfReady();
  }

  void _completeIfReady() {
    if (_schedulingFinished && _pendingIds.isEmpty && !_completer.isCompleted) {
      _completer.complete();
    }
  }
}
