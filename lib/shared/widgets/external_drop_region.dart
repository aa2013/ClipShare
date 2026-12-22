import 'package:clipshare/shared/utils/in_app_drag_tracker.dart';
import 'package:flutter/widgets.dart';
import 'package:nativeapi_flutter/nativeapi_flutter.dart';

/// 外部文件拖入区：按窗口注册原生拖放目标，并忽略应用内拖拽产生的拖入事件。
class ExternalDropRegion extends StatelessWidget {
  const ExternalDropRegion({
    super.key,
    required this.window,
    required this.onDragActiveChanged,
    required this.onDropped,
    required this.child,
  });

  /// 拖放目标所属窗口。
  final Window window;

  /// 外部拖入悬停状态变化；应用内拖拽不进入悬停态，并复位残留状态。
  final ValueChanged<bool> onDragActiveChanged;

  /// 外部文件松手投放后的文件路径。
  final ValueChanged<List<String>> onDropped;

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return DropRegion(
      window: window,
      onDragEntered: (_) {
        // 应用内拖拽不展示发送遮罩。
        if (InAppDragTracker.isActive) {
          onDragActiveChanged(false);
          return;
        }
        onDragActiveChanged(true);
      },
      onDragExited: () => onDragActiveChanged(false),
      onDropped: (details) {
        // 应用内拖拽不加入待发列表。
        if (InAppDragTracker.isActive) {
          onDragActiveChanged(false);
          return;
        }
        onDropped(details.filePaths);
      },
      child: child,
    );
  }
}
