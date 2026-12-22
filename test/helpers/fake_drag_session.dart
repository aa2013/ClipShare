import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:super_drag_and_drop/super_drag_and_drop.dart';

/// 可控的拖拽会话替身：仅用于驱动会话完成通知。
class FakeDragSession implements DragSession {
  final _dragging = ValueNotifier<bool>(false);
  final _completed = ValueNotifier<DropOperation?>(null);
  final _location = ValueNotifier<ui.Offset?>(null);

  @override
  ValueListenable<bool> get dragging => _dragging;

  @override
  bool get dragStarted => _dragging.value || _completed.value != null;

  @override
  ValueListenable<DropOperation?> get dragCompleted => _completed;

  @override
  ValueListenable<ui.Offset?> get lastScreenLocation => _location;

  @override
  Future<List<Object?>?> getLocalData() async => null;

  /// 模拟拖拽以 [operation] 结束。
  void complete(DropOperation operation) {
    _completed.value = operation;
  }

  void dispose() {
    _dragging.dispose();
    _completed.dispose();
    _location.dispose();
  }
}
