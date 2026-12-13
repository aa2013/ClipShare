// ignore_for_file: implementation_imports, invalid_use_of_internal_member

import 'dart:ui';

import 'package:clipshare/core/constants/app_constants.dart';
import 'package:clipshare/core/platform/desktop/window/popup_window/popup_window_slot.dart';
import 'package:clipshare/l10n/l10n.dart';
import 'package:clipshare/shared/enums/popup_window/popup_kind.dart';
import 'package:flutter/scheduler.dart' show SchedulerBinding, SchedulerPhase;
import 'package:flutter/src/widgets/_window.dart' as fw;
import 'package:nativeapi_flutter/nativeapi_flutter.dart';
import 'package:nativeapi_flutter/windowing.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'popup_windows_provider.g.dart';

/// 桌面多窗口弹窗的槽位管理。
///
/// 弹窗首次打开时创建原生窗口并常驻，之后只隐藏/显示，保留页面状态；
/// 点击原生关闭按钮同样收敛为隐藏，只有应用退出才销毁窗口。
@Riverpod(keepAlive: true)
class PopupWindows extends _$PopupWindows {
  /// 槽位表同时是状态的来源；[state] 只负责通知宿主重建。
  final Map<PopupKind, PopupWindowSlot> _slots = {};

  @override
  Map<PopupKind, PopupWindowSlot> build() {
    ref.onDispose(_disposeWindows);
    return const {};
  }

  /// 切换弹窗显示：未创建则创建，已显示则隐藏，已隐藏则显示并置前。
  void toggle(PopupKind kind) {
    final slot = _slots[kind];
    if (slot == null) {
      _create(kind);
      return;
    }
    if (slot.visible) {
      _hide(slot);
    } else {
      _show(slot);
    }
  }

  /// 销毁全部弹窗；仅应用退出时调用。
  void destroyAll() {
    if (_slots.isEmpty) {
      return;
    }
    final slots = _slots.values.toList(growable: false);
    _slots.clear();
    state = const {};
    for (final slot in slots) {
      if (!slot.controller.isDestroyed) {
        slot.controller.destroy();
      }
    }
  }

  /// 创建弹窗并挂载视图，首帧渲染后由引擎自动显示。
  void _create(PopupKind kind) {
    // 窗口创建会同步驱动新 view 的首帧，只能在调度器空闲时调用；
    // 帧内调用（build / 帧回调）会让调度器重入并触发框架断言。
    assert(SchedulerBinding.instance.schedulerPhase == SchedulerPhase.idle);
    final controller = fw.WindowController(
      size: _sizeOf(kind),
      title: kind.title,
      delegate: _PopupWindowDelegate(() => _handleCloseRequested(kind)),
    );
    final window = controller.nativeWindow;
    // 弹窗自绘标题栏，隐藏原生标题栏并保留缩放边框与阴影。
    window?.titleBarStyle = TitleBarStyle.hidden;
    // 浮层只需要最小化与关闭，不提供最大化。
    window?.isMaximizable = false;
    // 弹窗压在主窗口之上，且不占任务栏与 Alt+Tab 位置。
    window?.isAlwaysOnTop = true;
    window?.isVisibleInTaskbar = false;
    _slots[kind] = PopupWindowSlot(
      kind: kind,
      title: kind.title,
      controller: controller,
      window: window,
    );
    _publish();
  }

  /// 隐藏弹窗并停掉其动画；窗口与页面状态保留。
  void _hide(PopupWindowSlot slot) {
    slot.visible = false;
    slot.window?.hide();
    _publish();
  }

  /// 显示并置前弹窗。
  void _show(PopupWindowSlot slot) {
    slot.visible = true;
    slot.window?.show();
    slot.window?.focus();
    _publish();
  }

  /// 按原生窗口 id 隐藏弹窗；供弹窗标题栏的关闭按钮复用。
  void hideByWindowId(WindowId windowId) {
    for (final slot in _slots.values) {
      if (slot.window?.id == windowId) {
        _hide(slot);
        return;
      }
    }
  }

  /// 弹窗被最小化后同步隐藏状态，使下一次切换直接恢复显示。
  void markMinimizedByWindowId(WindowId windowId) {
    for (final slot in _slots.values) {
      if (slot.window?.id == windowId) {
        slot.visible = false;
        _publish();
        return;
      }
    }
  }

  /// 根据窗口获取弹窗类型，返回null表示是主窗口
  PopupKind? kindByWindowId(WindowId windowId){
    for (final entry in _slots.entries) {
      final slot = entry.value;
      if (slot.window?.id == windowId) {
        return entry.key;
      }
    }
    return null;
  }

  /// 原生关闭按钮收敛为隐藏，与再次触发快捷键的行为一致。
  void _handleCloseRequested(PopupKind kind) {
    final slot = _slots[kind];
    if (slot == null) {
      return;
    }
    _hide(slot);
  }

  /// 发布槽位快照，触发宿主重建。
  void _publish() {
    state = Map.unmodifiable(_slots);
  }

  /// 宿主销毁时释放原生窗口。
  void _disposeWindows() {
    for (final slot in _slots.values) {
      if (!slot.controller.isDestroyed) {
        slot.controller.destroy();
      }
    }
    _slots.clear();
  }

  /// 弹窗初始内容尺寸；宽度低于小屏阈值时页面会走小屏布局。
  Size _sizeOf(PopupKind kind) {
    return switch (kind) {
      .history => defaultPopupWindowSize,
    };
  }
}

/// 把原生窗口关闭事件收敛为隐藏，不销毁窗口。
class _PopupWindowDelegate extends fw.WindowControllerDelegate {
  _PopupWindowDelegate(this.onCloseRequested);

  final void Function() onCloseRequested;

  @override
  void onWindowCloseRequested(fw.WindowController controller) {
    onCloseRequested();
  }
}
