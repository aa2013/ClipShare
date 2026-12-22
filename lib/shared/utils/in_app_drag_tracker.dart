import 'package:super_drag_and_drop/super_drag_and_drop.dart';

/// 跟踪应用内原生拖拽会话，供拖放目标识别来自同一应用的拖拽。
///
/// 原生拖放层不区分来源；应用内拖拽（如历史卡片拖出）经过主窗口或发送弹窗时，
/// 拖放目标据此忽略悬停提示与投放处理。
class InAppDragTracker {
  InAppDragTracker._();

  /// 进行中的应用内拖拽会话集合；会话结束（含取消）后自动移除。
  static final _sessions = <DragSession>{};

  /// 当前是否存在进行中的应用内拖拽。
  static bool get isActive => _sessions.isNotEmpty;

  /// 登记 [session] 为应用内拖拽，并在会话结束时移除。
  ///
  /// 重复登记同一会话不会叠加计数。
  static void begin(DragSession session) {
    if (_sessions.contains(session)) {
      return;
    }
    void onCompleted() {
      if (!_sessions.remove(session)) {
        return;
      }
      session.dragCompleted.removeListener(onCompleted);
    }

    _sessions.add(session);
    session.dragCompleted.addListener(onCompleted);
    // 会话可能在登记前已结束，立即清理避免状态滞留。
    if (session.dragCompleted.value != null) {
      onCompleted();
    }
  }
}
