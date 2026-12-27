import 'dart:io';

import 'package:clipshare/core/database/app_database.dart';
import 'package:clipshare/core/database/extensions/history_extension.dart';
import 'package:clipshare/core/platform/desktop/window/window_provider.dart';
import 'package:clipshare/shared/extensions/context_extension.dart';
import 'package:clipshare/shared/utils/in_app_drag_tracker.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nativeapi_flutter/nativeapi_flutter.dart';
import 'package:nativeapi_flutter/windowing.dart';

/// 使历史卡片可作为原生拖拽源，拖出到文件管理器或文本输入框。
///
/// 图片/文件按文件路径拖出，文本按纯文本拖出。
///
/// 原生拖放目标按窗口注册，多窗口下必须显式传入所属窗口，否则交给组件
/// 按焦点自行挑选时可能落到别的窗口。
class HistoryNativeDragItemWrapper extends ConsumerWidget {
  /// 待拖出的历史记录。
  final History history;

  /// 卡片内容。
  final Widget child;

  const HistoryNativeDragItemWrapper({
    super.key,
    required this.history,
    required this.child,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final window = _windowOf(context, ref);
    if (window == null) {
      return child;
    }
    final file = _sourceFile;
    // 本地文件已被删除时不可拖出，退化为普通内容。
    if (file != null && !file.existsSync()) {
      return child;
    }
    return DragOutArea(
      window: window,
      filePaths: file == null ? const [] : [file.path],
      text: file == null ? _dragText : null,
      operation: DragOperation.copy,
      onDragStarted: InAppDragTracker.begin,
      onDragEnded: (_) => InAppDragTracker.end(),
      child: child,
    );
  }

  /// 拖出所用的源文件；文本类历史没有对应文件。
  File? get _sourceFile {
    if (!history.isImage && !history.isFile) {
      return null;
    }
    return File(history.content);
  }

  /// 文本类历史的拖出内容；通知类优先取通知正文。
  String get _dragText {
    if (history.isNotification) {
      return history.notificationContent ?? '';
    }
    return history.content;
  }

  /// 卡片所在窗口：弹窗取自身原生窗口，主窗口取启动期注入的句柄。
  Window? _windowOf(BuildContext context, WidgetRef ref) {
    final controller = context.popupWindowController;
    if (controller == null) {
      return ref.read(mainWindowProvider);
    }
    return nativeWindowOf(controller);
  }
}
