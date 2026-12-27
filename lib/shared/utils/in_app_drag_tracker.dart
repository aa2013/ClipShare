/// 跟踪应用内原生拖拽会话，供拖放目标识别来自同一应用的拖拽。
///
/// 原生拖放层不区分来源；应用内拖拽（如历史卡片拖出）经过主窗口或发送弹窗时，
/// 拖放目标据此忽略悬停提示与投放处理。
class InAppDragTracker {
  InAppDragTracker._();

  static bool _active = false;

  /// 当前是否存在进行中的应用内拖拽。
  static bool get isActive => _active;

  /// 标记应用内拖拽开始。
  static void begin() {
    _active = true;
  }

  /// 标记应用内拖拽结束；投放、取消与失败都要调用。
  static void end() {
    _active = false;
  }
}
