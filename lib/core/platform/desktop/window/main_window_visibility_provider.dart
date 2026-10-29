import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'main_window_visibility_provider.g.dart';

/// 主窗口可见状态：窗口已显示且未最小化。
///
/// 桌面端由窗口事件维护；移动端没有主窗口概念，恒为可见。
@Riverpod(keepAlive: true)
class MainWindowVisibility extends _$MainWindowVisibility {
  @override
  bool build() {
    return true;
  }

  /// 更新主窗口可见状态；状态未变化时不通知监听者。
  void update({required bool visible}) {
    if (state == visible) {
      return;
    }
    state = visible;
  }
}
