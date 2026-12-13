import 'dart:async';

import 'package:clipshare/core/constants/app_constants.dart';
import 'package:clipshare/core/constants/default_settings_constants.dart';
import 'package:clipshare/core/extensions/ref_extension.dart';
import 'package:clipshare/core/platform/desktop/window/main_window_provider.dart';
import 'package:clipshare/core/runtime/app_state/app_state.dart';
import 'package:clipshare/core/runtime/app_state/app_state_provider.dart';
import 'package:clipshare/l10n/l10n.dart';
import 'package:clipshare/shared/extensions/context_extension.dart';
import 'package:clipshare/shared/widgets/layouts/platform_title_button.dart';
import 'package:clipshare_ui/clipshare_ui.dart';
import 'package:flutter_material_design_icons/flutter_material_design_icons.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nativeapi_flutter/nativeapi_flutter.dart';

/// 小屏预览窗口尺寸，与原型移动端壳一致。
const _compactWindowSize = Size(384, 679);

/// 顶栏 debug 快捷切换大小屏按钮。
///
/// 宽屏时记住当前窗口矩形并缩到移动端宽度，小屏时还原切换前的窗口；
/// 最大化状态下先还原窗口再调整尺寸。切换结果持久化，debug 启动时还原。
class DebugScreenToggleButton extends ConsumerStatefulWidget {
  /// 按钮边长，跟随所在平台标题栏高度。
  final double size;

  const DebugScreenToggleButton({super.key, required this.size});

  @override
  ConsumerState<DebugScreenToggleButton> createState() =>
      _DebugScreenToggleButtonState();
}

class _DebugScreenToggleButtonState
    extends ConsumerState<DebugScreenToggleButton> {
  /// 切到小屏前的窗口矩形，切回大屏时原样还原。
  Rect? _wideBounds;

  /// 启动还原只触发一次。
  bool _restoreTriggered = false;

  Window? get _window => ref.read(mainWindowProvider);

  @override
  void initState() {
    super.initState();
    // 初始化完成后按持久化的切换状态还原大小屏。
    ref.listenManual<AppInitStatus>(
      appStateProvider.select((state) => state.initStatus),
      _onInitStatusChanged,
      fireImmediately: true,
    );
  }

  @override
  Widget build(BuildContext context) {
    final compact = context.isCompactScreen;
    return CTooltip(
      message: l10n.debugToggleScreenSize,
      // 标题栏位于 Navigator 浮层之外，提示挂到根导航器浮层。
      overlayResolver: () => navigatorKey.currentState?.overlay,
      child: PlatformTitleButton(
        size: widget.size,
        // 图标表示点击后的目标形态：宽屏显示手机，小屏显示显示器。
        icon: compact ? MdiIcons.monitor : MdiIcons.cellphone,
        onTap: _toggle,
      ),
    );
  }

  /// 初始化完成时触发一次记忆还原，仅 debug 构建生效。
  void _onInitStatusChanged(AppInitStatus? previous, AppInitStatus next) {
    if (next != .initialized || _restoreTriggered) {
      return;
    }
    _restoreTriggered = true;
    assert(() {
      unawaited(_restoreRememberedMode());
      return true;
    }());
  }

  /// 启动完成后按记忆值还原小屏；窗口已按偏好尺寸显示，这里只负责缩到小屏。
  Future<void> _restoreRememberedMode() async {
    final configDao = ref.configDao;
    final compact = await configDao.getConfigByKey(.debugCompactScreen, false);
    if (!mounted || !compact) {
      return;
    }
    if (context.isCompactScreen) {
      return;
    }
    _unmaximizeIfNeeded();
    _applyCompact();
  }

  /// 按当前宽度在移动端尺寸与大屏尺寸之间切换，并记录切换结果。
  Future<void> _toggle() async {
    final compact = context.isCompactScreen;
    _unmaximizeIfNeeded();
    if (compact) {
      _restoreWide();
      await _rememberCompactMode(false);
      return;
    }
    _applyCompact();
    await _rememberCompactMode(true);
  }

  /// 最大化状态下先还原窗口，否则无法按目标尺寸调整。
  void _unmaximizeIfNeeded() {
    final window = _window;
    if (window == null || !window.isMaximized) {
      return;
    }
    window.unmaximize();
  }

  /// 记录当前宽屏矩形后缩到移动端尺寸。
  void _applyCompact() {
    final window = _window;
    if (window == null) {
      return;
    }
    _wideBounds = window.bounds.toRect();
    window.setSize(_compactWindowSize.toNative(), false);
    window.center();
  }

  /// 切回大屏：优先还原切换前的位置与尺寸，没有记录时回落到默认窗口大小。
  void _restoreWide() {
    final window = _window;
    if (window == null) {
      return;
    }
    final bounds = _wideBounds;
    if (bounds != null) {
      window.bounds = bounds.toNative();
      return;
    }
    window.setSize(defaultWindowSize.toNative(), false);
    window.center();
  }

  /// 记录大小屏切换状态，供下次 debug 启动还原。
  Future<void> _rememberCompactMode(bool compact) async {
    final configDao = ref.configDao;
    await configDao.addOrUpdate(.debugCompactScreen, compact.toString());
  }
}
