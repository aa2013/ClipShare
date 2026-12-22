import 'dart:async';

import 'package:clipshare/core/services/history/missing_data_sync_progress_provider.dart';
import 'package:clipshare_ui/clipshare_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// 小屏顶栏同步进度 pill 的显示相位。
enum _SyncChipPhase {
  /// 隐藏
  hidden,

  /// 补数进行中
  running,

  /// 补数完成保持期
  done,
}

/// 小屏顶栏同步进度 pill：按补数相位显隐，完成后停留片刻再淡出。
class CompactSyncChip extends ConsumerStatefulWidget {
  /// 完成态保持时长：先让对勾被看见再整体淡出。
  static const doneHoldDuration = Duration(milliseconds: 1500);

  /// 点击回调，宿主据此打开各设备同步进度面板。
  final VoidCallback? onTap;

  const CompactSyncChip({super.key, this.onTap});

  @override
  ConsumerState<CompactSyncChip> createState() => _CompactSyncChipState();
}

class _CompactSyncChipState extends ConsumerState<CompactSyncChip> {
  /// 当前显示相位。
  var _phase = _SyncChipPhase.hidden;

  /// 完成态保持计时。
  Timer? _doneTimer;

  @override
  void initState() {
    super.initState();
    _phase = _phaseOf(ref.read(missingDataSyncProgressProvider));
    if (_phase == _SyncChipPhase.done) {
      _startDoneTimer();
    }
  }

  @override
  void dispose() {
    _doneTimer?.cancel();
    super.dispose();
  }

  /// 按进度状态映射显示相位。
  _SyncChipPhase _phaseOf(MissingDataSyncProgressState progress) {
    if (progress.completed) {
      return _SyncChipPhase.done;
    }
    if (progress.syncing) {
      return _SyncChipPhase.running;
    }
    return _SyncChipPhase.hidden;
  }

  /// 进度变化时切换相位：进行中常显，完成态保持后隐藏，空闲直接隐藏。
  void _applyProgress(MissingDataSyncProgressState progress) {
    final next = _phaseOf(progress);
    if (next == _phase) {
      return;
    }
    _doneTimer?.cancel();
    _doneTimer = null;
    _setPhase(next);
    if (next == _SyncChipPhase.done) {
      _startDoneTimer();
    }
  }

  /// 启动完成态保持计时，超时后隐藏。
  void _startDoneTimer() {
    _doneTimer = Timer(CompactSyncChip.doneHoldDuration, () {
      _doneTimer = null;
      _setPhase(_SyncChipPhase.hidden);
    });
  }

  /// 更新相位并触发重建。
  void _setPhase(_SyncChipPhase phase) {
    if (!mounted) {
      return;
    }
    setState(() => _phase = phase);
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(missingDataSyncProgressProvider, (previous, next) {
      _applyProgress(next);
    });
    final progress = ref.watch(missingDataSyncProgressProvider);
    final total = progress.sumTotal;
    final percent = total == 0 ? 0.0 : progress.sumSeq * 100 / total;
    return AnimatedSwitcher(
      duration: context.cMotion.micro,
      child: _phase == _SyncChipPhase.hidden
          ? const SizedBox.shrink(key: ValueKey('hidden'))
          : CSyncChip(
              key: const ValueKey('chip'),
              done: progress.sumSeq,
              total: total,
              percent: percent,
              onTap: widget.onTap,
            ),
    );
  }
}
