import 'package:clipshare/core/constants/app_constants.dart';
import 'package:clipshare/l10n/l10n.dart';
import 'package:clipshare/shared/extensions/context_extension.dart';
import 'package:clipshare/shared/widgets/layouts/platform_title_button.dart';
import 'package:clipshare_ui/clipshare_ui.dart';
import 'package:flutter_material_design_icons/flutter_material_design_icons.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:window_manager/window_manager.dart';

/// 小屏预览窗口尺寸，与原型移动端壳一致。
const _compactWindowSize = Size(384, 679);

/// 没有可还原的大屏矩形时使用的默认窗口大小。
const _wideWindowSize = Size(1000, 650);

/// 顶栏 debug 快捷切换大小屏按钮。
///
/// 宽屏时记住当前窗口矩形并缩到移动端宽度，小屏时还原切换前的窗口；
/// 最大化状态下先还原窗口再调整尺寸。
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

  /// 按当前宽度在移动端尺寸与大屏尺寸之间切换。
  Future<void> _toggle() async {
    final compact = context.isCompactScreen;
    final maximized = await windowManager.isMaximized();
    if (maximized) {
      await windowManager.unmaximize();
    }
    if (compact) {
      await _restoreWide();
      return;
    }
    _wideBounds = await windowManager.getBounds();
    await windowManager.setSize(_compactWindowSize);
    await windowManager.center();
  }

  /// 切回大屏：优先还原切换前的位置与尺寸，没有记录时回落到默认窗口大小。
  Future<void> _restoreWide() async {
    final bounds = _wideBounds;
    if (bounds != null) {
      await windowManager.setBounds(bounds);
      return;
    }
    await windowManager.setSize(_wideWindowSize);
    await windowManager.center();
  }
}
