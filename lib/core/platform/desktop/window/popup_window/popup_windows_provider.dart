// ignore_for_file: implementation_imports, invalid_use_of_internal_member

import 'dart:async';
import 'dart:math';
import 'dart:ui';

import 'package:clipshare/core/constants/app_constants.dart';
import 'package:clipshare/core/constants/platform_constants.dart';
import 'package:clipshare/core/extensions/ref_extension.dart';
import 'package:clipshare/core/platform/desktop/window/popup_window/popup_window_slot.dart';
import 'package:clipshare/core/platform/desktop/window/window_control_provider.dart';
import 'package:clipshare/core/settings/preference/preference_settings.dart';
import 'package:clipshare/core/settings/preference/preference_settings_provider.dart';
import 'package:clipshare/shared/enums/config_key.dart';
import 'package:clipshare/shared/enums/popup_window/popup_kind.dart';
import 'package:clipshare/shared/extensions/size_extension.dart';
import 'package:clipshare/shared/utils/log.dart';
import 'package:desktop_click_outside/desktop_click_outside.dart';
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
  static const tag = 'PopupWindows';

  /// 槽位表同时是状态的来源；[state] 只负责通知宿主重建。
  final Map<PopupKind, PopupWindowSlot> _slots = {};

  PreferenceSettings? get _preference => ref.read(preferenceSettingsProvider).value;

  /// 外部点击监听订阅；null 表示未订阅。
  StreamSubscription<void>? _outsideClickSubscription;

  /// 外部点击监听是否已启动，避免重复请求原生侧。
  bool _outsideClickWatching = false;

  /// 指定窗口的窗体控制能力。
  WindowControlNotifier _windowControlOf(WindowId windowId) {
    return ref.read(windowControlProvider(windowId).notifier);
  }

  /// 指定窗口是否被标题栏 pin 固定。
  bool _pinnedOf(WindowId windowId) {
    return ref.read(windowControlProvider(windowId)).historyPopupPinned;
  }

  @override
  Map<PopupKind, PopupWindowSlot> build() {
    ref.onDispose(_disposeWindows);
    return const {};
  }

  /// 热键驱动的弹窗切换：按偏好决定关闭、重定位或显示，并恢复记忆的位置/尺寸。
  /// 返回切换后的可见状态：显示/保持显示为 true，执行隐藏为 false。
  Future<bool> toggle(PopupKind kind) async {
    final preference = await ref.read(preferenceSettingsProvider.future);
    final slot = _slots[kind];
    if (slot != null && slot.visible) {
      // 偏好为使用相同快捷键关闭
      if (preference.closeOnSameHotKey) {
        _hide(slot);
        return false;
      }
      // 偏好为不关闭：不隐藏弹窗，直接重新定位到光标处并置前，
      // 避免隐藏 active 弹窗触发前台窗口变化造成闪烁。
      _applyPosition(slot, preference);
      _presentWindow(slot);
      return true;
    }
    if (slot == null) {
      // 首次创建时按偏好恢复记忆的尺寸
      final rememberedSize = preference.rememberPopupWindowSize ? _rememberedSizeOf(kind, preference) : null;
      _create(kind, restoredSize: rememberedSize);
    }
    final current = _slots[kind]!;
    _applyPosition(current, preference);
    _show(current);
    return true;
  }

  /// 销毁全部弹窗；仅应用退出时调用。
  void destroyAll() {
    if (_slots.isEmpty) {
      return;
    }
    final slots = _slots.values.toList(growable: false);
    _slots.clear();
    state = const {};
    _stopOutsideClickWatch();
    for (final slot in slots) {
      _removeWindowListener(slot);
      if (!slot.controller.isDestroyed) {
        slot.controller.destroy();
      }
    }
  }

  /// 托盘菜单首次显示前停放的屏幕外坐标，避免以默认占位尺寸在光标处闪现。
  static const _offscreenPosition = Offset(-32000, -32000);

  /// 预创建托盘菜单窗口并保持隐藏，让首次右键只做显示而不触发新建窗口。
  ///
  /// 新建 Flutter 窗口会连带激活窗口与首帧默认尺寸显示；提前把窗口建好并
  /// 隐藏，首次右键时尺寸已完成首帧测量，不会闪占位尺寸，也不会带起主窗口。
  void prepareTrayMenu() {
    const kind = PopupKind.trayMenu;
    if (_slots[kind] != null) {
      return;
    }
    _create(kind);
    final slot = _slots[kind]!;
    slot.visible = false;
    final window = slot.window;
    if (window == null) {
      return;
    }
    window.position = _offscreenPosition.toNative();
    window.hide();
  }

  /// 托盘菜单弹窗在光标处显示或重新定位；不参与尺寸/位置记忆。
  Future<void> toggleTrayMenu() async {
    final slot = _slots[PopupKind.trayMenu];
    if (slot == null) {
      _create(PopupKind.trayMenu);
    }
    final current = _slots[PopupKind.trayMenu]!;
    // 首次打开时内容还没布局，先停在屏幕外；待首帧测量回传尺寸后再定位显示。
    if (!current.sizeMeasured) {
      current.visible = true;
      current.window?.position = _offscreenPosition.toNative();
      _publish();
      return;
    }
    _applyPosition(current, _preference ?? const PreferenceSettings());
    _show(current);
  }

  /// 按菜单内容尺寸调整托盘窗口客户区，并按新外框尺寸重新定位；
  /// 内容尺寸与原生外框尺寸分开处理，避免 Windows 非客户区挤压菜单视口。
  void applyTrayMenuSize(Size size) {
    // 改客户区尺寸会同步驱动新帧，帧内调用会让调度器重入并触发框架断言。
    assert(SchedulerBinding.instance.schedulerPhase == SchedulerPhase.idle);
    final slot = _slots[PopupKind.trayMenu];
    final window = slot?.window;
    if (slot == null || window == null) {
      return;
    }
    final firstMeasure = !slot.sizeMeasured;
    slot.sizeMeasured = true;
    if (window.contentSize.toSize() != size) {
      window.contentSize = size.toNative();
    }
    if (!slot.visible) {
      // 预创建阶段引擎首帧会自动显示窗口，这里重新隐藏，保持屏幕外不可见。
      window.hide();
      return;
    }
    if (firstMeasure) {
      // 尺寸就绪后才真正显示到光标处，避免先露默认尺寸窗口再缩放。
      _applyPosition(slot, _preference ?? const PreferenceSettings());
      _show(slot);
      return;
    }
    _applyPosition(slot, _preference ?? const PreferenceSettings());
  }

  /// 创建弹窗并挂载视图，首帧渲染后由引擎自动显示。
  /// [restoredSize] 为记忆的弹窗尺寸，未记忆时使用默认尺寸。
  void _create(PopupKind kind, {Size? restoredSize}) {
    // 窗口创建会同步驱动新 view 的首帧，只能在调度器空闲时调用；
    // 帧内调用（build / 帧回调）会让调度器重入并触发框架断言。
    assert(SchedulerBinding.instance.schedulerPhase == SchedulerPhase.idle);
    final controller = fw.WindowController(
      size: restoredSize ?? _sizeOf(kind),
      title: kind.title,
      delegate: _PopupWindowDelegate(() => _handleCloseRequested(kind)),
    );
    final window = controller.nativeWindow;
    // 弹窗默认隐藏系统标题栏（macOS 保留系统标题栏）；托盘菜单进一步移除原生非客户区边框。
    if (isMacOS) {
      window?.setContentUnderTitleBar(true);
    }
    else if (isUseCustomTitleBar) {
      window?.titleBarStyle = .hidden;
    }
    // 浮层只需要关闭，不提供最小化与最大化。
    window?.isMinimizable = false;
    window?.isMaximizable = false;
    // 弹窗压在主窗口之上，且不占任务栏与 Alt+Tab 位置。
    window?.isAlwaysOnTop = true;
    window?.isVisibleInTaskbar = false;
    // 托盘菜单不参与缩放，固定为内容尺寸。
    if (kind == .trayMenu) {
      window?.isResizable = false;
    }
    _slots[kind] = PopupWindowSlot(
      kind: kind,
      title: kind.title,
      controller: controller,
      window: window,
    );
    _watchWindowEvents(kind);
    _publish();
  }

  /// 隐藏弹窗并停掉其动画；窗口与页面状态保留，按偏好记忆位置。
  void _hide(PopupWindowSlot slot) {
    slot.visible = false;
    final window = slot.window;
    // 托盘菜单在焦点状态直接隐藏时，系统会把前台交给同进程下一个窗口（主窗口）；
    // 先失焦把前台还给弹出前的窗口，再隐藏。
    if (slot.kind == .trayMenu && (window?.isFocused ?? false)) {
      window?.blur();
    }
    window?.hide();
    _syncOutsideClickWatch();
    unawaited(_saveHistoryPosition(slot));
    _publish();
  }

  /// 显示并置前弹窗。
  void _show(PopupWindowSlot slot) {
    slot.visible = true;
    slot.focusedSinceShown = false;
    // 每次重开都回到未固定状态，失焦关闭重新生效。
    final windowId = slot.window?.id;
    if (windowId != null) {
      final windowControl = _windowControlOf(windowId);
      windowControl.setHistoryPopupPinned(false);
    }
    _presentWindow(slot);
    _syncOutsideClickWatch();
    _publish();
  }

  /// 按弹窗类型显示并置前：历史弹窗不激活显示，其余弹窗显示后聚焦。
  void _presentWindow(PopupWindowSlot slot) {
    final window = slot.window;
    if (window == null) {
      return;
    }
    if (slot.kind.autoFocusOnShow) {
      window.show();
      window.focus();
    } else {
      window.showInactive();
    }
    // Linux GTK3 后端的 keep-above 只对已映射窗口生效，创建期（未映射）设置的
    // 置顶会被窗口管理器静默丢弃且 map 后无补发，显示后需重设一次。
    window.isAlwaysOnTop = true;
  }

  /// 启动全局外部点击监听（跨应用捕获鼠标按下）。
  ///
  /// 插件以「点击不属于本进程其它弹窗窗口」为判定，宽限为零：
  /// 弹窗由热键唤起，不存在打开它的那次点击被误判为外部的风险。
  void _startOutsideClickWatch() {
    if (_outsideClickWatching) {
      return;
    }
    _outsideClickWatching = true;
    _outsideClickSubscription ??= DesktopClickOutside.instance.onClickOutside.listen((_) => _handleOutsideClick());
    unawaited(_runOutsideClickCommand(DesktopClickOutside.instance.startWatching(gracePeriod: Duration.zero), 'start'));
  }

  /// 停止全局外部点击监听，释放订阅与原生监听。
  void _stopOutsideClickWatch() {
    if (!_outsideClickWatching) {
      return;
    }
    _outsideClickWatching = false;
    unawaited(_outsideClickSubscription?.cancel());
    _outsideClickSubscription = null;
    unawaited(_runOutsideClickCommand(DesktopClickOutside.instance.stopWatching(), 'stop'));
  }

  /// 平台不支持或原生调用失败时只记录日志，不打断弹窗显示流程。
  Future<void> _runOutsideClickCommand(Future<void> command, String action) async {
    try {
      await command;
    } catch (err) {
      logger.warn(PopupWindows.tag, '$action outside click watch failed: $err');
    }
  }

  /// 有弹窗显示且需要外部点击监听时保持监听，否则停止。
  void _syncOutsideClickWatch() {
    final needed = _slots.values.any((slot) => slot.visible && slot.kind.usesOutsideClickWatch);
    if (needed) {
      _startOutsideClickWatch();
      return;
    }
    _stopOutsideClickWatch();
  }

  /// 外部点击落在弹窗之外：对需要该策略的可见弹窗按偏好尝试关闭。
  void _handleOutsideClick() {
    final targets = _slots.values.where((slot) => slot.visible && slot.kind.usesOutsideClickWatch).toList(growable: false);
    for (final slot in targets) {
      _hideIfAutoClose(slot);
    }
  }

  /// 按偏好隐藏指定弹窗：开启失焦自动关闭且未固定时才隐藏；
  /// 托盘菜单始终失焦即关，不读偏好。
  ///
  /// 供失焦事件与弹窗内粘贴成功后复用。
  void hideIfAutoClose(WindowId windowId) {
    for (final slot in _slots.values) {
      if (slot.window?.id == windowId) {
        _hideIfAutoClose(slot);
        return;
      }
    }
  }

  /// 隐藏弹窗但保留槽位与页面状态；托盘菜单不受偏好与 pin 影响。
  void _hideIfAutoClose(PopupWindowSlot slot) {
    if (!slot.visible) {
      return;
    }
    if (slot.kind == .trayMenu) {
      _hide(slot);
      return;
    }
    if (_preference?.autoClosePopupOnBlur != true) {
      return;
    }
    if (_isPinned(slot)) {
      return;
    }
    _hide(slot);
  }

  /// 弹窗是否被标题栏 pin 固定；窗口句柄缺失时按未固定处理。
  bool _isPinned(PopupWindowSlot slot) {
    final windowId = slot.window?.id;
    if (windowId == null) {
      return false;
    }
    return _pinnedOf(windowId);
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

  /// 按类型隐藏弹窗；槽位不存在或已隐藏时为无操作。
  void hideByKind(PopupKind kind) {
    final slot = _slots[kind];
    if (slot == null || !slot.visible) {
      return;
    }
    _hide(slot);
  }

  /// 弹窗被最小化后同步隐藏状态，使下一次切换直接恢复显示。
  void markMinimizedByWindowId(WindowId windowId) {
    for (final slot in _slots.values) {
      if (slot.window?.id == windowId) {
        slot.visible = false;
        _syncOutsideClickWatch();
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

  /// 计算并应用弹窗显示位置。
  void _applyPosition(PopupWindowSlot slot, PreferenceSettings preference) {
    final window = slot.window;
    if (window == null) {
      return;
    }
    final size = window.size.toSize();
    window.position = _computePosition(size, preference, slot.kind).toNative();
  }

  /// 计算弹窗显示位置：历史弹窗可记忆位置优先，其余弹窗跟随光标并优先弹在光标下方。
  Offset _computePosition(Size size, PreferenceSettings preference, PopupKind kind) {
    final cursor = DisplayManager.instance.getCursorPosition().toOffset();
    // 弹窗与光标/输入框的垂直间隔：弹下方贴紧光标下方，弹上方贴紧光标上方
    const gapAbove = 15.0;
    const gapBelow = 15.0;
    final workArea = _workAreaOf(cursor);
    // 取不到显示器信息时跳过屏幕收缩，直接按光标位置计算
    if (workArea == null) {
      return Offset(cursor.dx, cursor.dy + gapBelow);
    }
    // 弹窗可能比工作区宽/高，此时贴左/上边
    final maxX = max(workArea.left, workArea.right - size.width);
    final maxY = max(workArea.top, workArea.bottom - size.height);
    final posCfg = preference.historyDialogPosition;
    // 记忆位置：历史弹窗用户手动调整过的位置原样使用，仅收缩回屏幕内；
    // 位置配置项为历史弹窗专用，其他弹窗不读取，避免共用历史窗位置。
    final useRememberedPosition = kind == .history && preference.recordHistoryDialogPosition && posCfg != null;
    if (useRememberedPosition) {
      return Offset(
        min(maxX, max(workArea.left, posCfg.dx)),
        min(maxY, max(workArea.top, posCfg.dy)),
      );
    }
    // 托盘菜单贴着托盘图标（光标）侧下方弹出，与系统菜单视觉习惯一致；
    // 预创建窗口尺寸为默认值时跳过上下回退判定，待内容测量后重定位。
    if (kind == .trayMenu) {
      final x = min(maxX, max(workArea.left, cursor.dx));
      final belowY = cursor.dy + gapBelow;
      if (belowY + size.height <= workArea.bottom) {
        return Offset(x, belowY);
      }
      return Offset(x, min(maxY, max(workArea.top, cursor.dy - size.height - gapAbove)));
    }
    // 跟随光标：优先弹在光标/输入框下方，
    // 下方空间不足（光标靠近屏幕底部或弹窗较高）才弹到上方
    final x = min(maxX, max(workArea.left, cursor.dx));
    final belowY = cursor.dy + gapBelow;
    final aboveY = cursor.dy - size.height - gapAbove;
    final y = belowY + size.height <= workArea.bottom
        ? belowY
        : min(maxY, max(workArea.top, aboveY));
    return Offset(x, y);
  }

  /// 光标所在显示器的工作区；找不到包含光标的显示器时回退主显示器。
  Rect? _workAreaOf(Offset cursor) {
    final displays = DisplayManager.instance.getAll();
    for (final display in displays) {
      final bounds = Rect.fromLTWH(
        display.position.x,
        display.position.y,
        display.size.width,
        display.size.height,
      );
      if (bounds.contains(cursor)) {
        return display.workArea.toRect();
      }
    }
    return DisplayManager.instance.getPrimary()?.workArea.toRect();
  }

  /// 隐藏弹窗时按偏好记忆位置并刷新偏好缓存；仅历史弹窗有位置记忆。
  Future<void> _saveHistoryPosition(PopupWindowSlot slot) async {
    if (slot.kind != .history || _preference?.recordHistoryDialogPosition != true) {
      return;
    }
    final window = slot.window;
    if (window == null) {
      return;
    }
    final pos = window.position;
    await ref.configDao.addOrUpdate(.historyDialogPosition, '${pos.x}x${pos.y}');
    final _ = await ref.refresh(preferenceSettingsProvider.future);
  }

  /// 监听弹窗原生窗口事件：尺寸记忆与失焦自动关闭。
  void _watchWindowEvents(PopupKind kind) {
    final window = _slots[kind]?.window;
    if (window == null) {
      return;
    }
    final listenerId = window.addListener((event) {
      switch (event) {
        case WindowResizedEvent():
          unawaited(_saveSize(kind, event.newSize.toSize()));
        case WindowFocusedEvent():
          final slot = _slots[kind];
          if (slot != null && slot.visible) {
            slot.focusedSinceShown = true;
          }
        case WindowBlurredEvent():
          _handleBlurred(kind);
        case WindowEnteredFullScreenEvent():
          final windowId = _slots[kind]?.window?.id;
          if (windowId != null) {
            _windowControlOf(windowId).setFullScreen(true);
          }
        case WindowExitedFullScreenEvent():
          final windowId = _slots[kind]?.window?.id;
          if (windowId != null) {
            _windowControlOf(windowId).setFullScreen(false);
          }
        default:
      }
    });
    _slots[kind]?.listenerId = listenerId;
  }

  /// 失焦前等待托盘菜单首次获得焦点；其他弹窗按偏好处理失焦。
  void _handleBlurred(PopupKind kind) {
    final slot = _slots[kind];
    if (slot == null || !slot.visible) {
      return;
    }
    if (PopupWindowSlot.shouldIgnoreBlur(kind, slot.focusedSinceShown)) {
      return;
    }
    _hideIfAutoClose(slot);
  }

  /// 按偏好保存弹窗尺寸并刷新偏好缓存；托盘菜单尺寸固定不记忆。
  Future<void> _saveSize(PopupKind kind, Size size) async {
    if (_preference?.rememberPopupWindowSize != true) {
      return;
    }
    final key = switch (kind) {
      .history => ConfigKey.historyWindowSize,
      .send => ConfigKey.fileSenderWindowSize,
      _ => null,
    };
    if (key == null) {
      return;
    }
    await ref.configDao.addOrUpdate(key, size.str);
    final _ = await ref.refresh(preferenceSettingsProvider.future);
  }

  /// 摘除弹窗的原生事件监听。
  void _removeWindowListener(PopupWindowSlot slot) {
    final listenerId = slot.listenerId;
    slot.listenerId = null;
    if (listenerId != null) {
      slot.window?.removeListener(listenerId);
    }
  }

  /// 发布槽位快照，触发宿主重建。
  void _publish() {
    state = Map.unmodifiable(_slots);
  }

  /// 宿主销毁时释放原生窗口。
  void _disposeWindows() {
    _stopOutsideClickWatch();
    for (final slot in _slots.values) {
      _removeWindowListener(slot);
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
      .send => defaultPopupWindowSize,
      // 托盘菜单初始尺寸；内容测量后按实际尺寸调整。
      .trayMenu => defaultTrayMenuWindowSize,
    };
  }

  /// 各弹窗记忆的尺寸配置；托盘菜单无尺寸记忆。
  Size? _rememberedSizeOf(PopupKind kind, PreferenceSettings preference) {
    return switch (kind) {
      .history => preference.historyWindowSize,
      .send => preference.fileSenderWindowSize,
      _ => null,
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
