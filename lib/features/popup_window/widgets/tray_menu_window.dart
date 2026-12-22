import 'dart:async';

import 'package:clipshare/core/platform/desktop/window/popup_window/popup_windows_provider.dart';
import 'package:clipshare/core/platform/desktop/window/window_provider.dart';
import 'package:clipshare/l10n/l10n.dart';
import 'package:clipshare/shared/extensions/context_extension.dart';
import 'package:clipshare_ui/clipshare_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// 托盘右键菜单弹窗内容：应用主题样式的菜单面板。
///
/// 窗口无标题栏，内容即菜单本体；首帧布局后按内容实际尺寸回传
/// [PopupWindows.applyTrayMenuSize]，点击条目执行动作并隐藏窗口。
class TrayMenuWindow extends ConsumerStatefulWidget {
  const TrayMenuWindow({super.key});

  @override
  ConsumerState<TrayMenuWindow> createState() => _TrayMenuWindowState();
}

class _TrayMenuWindowState extends ConsumerState<TrayMenuWindow> with WidgetsBindingObserver {
  /// 内容尺寸回传用的全局 key，挂在最外层菜单面板上。
  final _panelKey = GlobalKey();

  /// 首次布局测得的自然尺寸；不随客户区缩放重新推导，避免视口限宽形成反馈。
  Size? _naturalSize;

  /// 上一次回传的尺寸；相同尺寸不重复回传，避免无意义的窗口 resize。
  Size? _reportedSize;

  /// 合并同一帧内的窗口指标通知。
  bool _sizeReportScheduled = false;

  PopupWindows get _popupWindows => ref.read(popupWindowsProvider.notifier);

  WindowNotifier get _windowService => ref.read(windowProvider.notifier);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _scheduleSizeReport();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  /// 窗口 DPI 变化后按新的物理像素网格对齐客户区。
  @override
  void didChangeMetrics() {
    _scheduleSizeReport();
  }

  /// 在布局完成后合并上报，原生 resize 产生的指标通知不会重复调整相同尺寸。
  void _scheduleSizeReport() {
    if (_sizeReportScheduled) {
      return;
    }
    _sizeReportScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      // 帧回调内同步改原生窗口尺寸会同步驱动新帧，重入调度器触发断言；
      // 延后到微任务，此时帧已结束、调度阶段已回到 idle。
      scheduleMicrotask(() {
        _sizeReportScheduled = false;
        if (mounted) {
          _reportSize();
        }
      });
    });
  }

  /// 首次测量菜单自然尺寸，按当前 view 的 DPR 向上对齐到整数物理像素。
  /// 原生客户区以整数物理像素保存，逻辑像素取整不能保证视口完整容纳内容。
  void _reportSize() {
    final box = _panelKey.currentContext?.findRenderObject() as RenderBox?;
    if (box == null || !box.hasSize) {
      return;
    }
    var naturalSize = _naturalSize;
    if (naturalSize == null) {
      final width = box.getMaxIntrinsicWidth(double.infinity).ceilToDouble();
      naturalSize = Size(width, box.getMinIntrinsicHeight(width).ceilToDouble());
      _naturalSize = naturalSize;
    }
    final dpr = View.of(context).devicePixelRatio;
    final size = Size((naturalSize.width * dpr).ceilToDouble() / dpr, (naturalSize.height * dpr).ceilToDouble() / dpr);
    if (_reportedSize == size) {
      return;
    }
    _reportedSize = size;
    _popupWindows.applyTrayMenuSize(size);
  }

  /// 执行动作后隐藏菜单窗口。
  void _runAndHide(VoidCallback action) {
    action();
    final windowId = context.popupWindowId;
    if (windowId != null) {
      _popupWindows.hideByWindowId(windowId);
    }
  }

  /// 菜单条目；与系统菜单保持一致的两项。
  List<CMenuEntry> _buildEntries(BuildContext context) {
    return [
      CMenuEntry.item(
        label: l10n.showMainWindow,
        icon: const Icon(Icons.open_in_new_rounded),
        onTap: () => _runAndHide(_windowService.showApp),
      ),
      const CMenuEntry.separator(),
      CMenuEntry.item(
        label: l10n.exitApp,
        icon: const Icon(Icons.logout_rounded),
        onTap: () => _runAndHide(() => unawaited(_windowService.exitApp())),
      ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final entries = _buildEntries(context);
    return Material(
      type: .transparency,
      // Esc 关闭菜单窗口。
      child: Focus(
        autofocus: true,
        onKeyEvent: (node, event) {
          if (event is! KeyDownEvent || event.logicalKey != LogicalKeyboardKey.escape) {
            return KeyEventResult.ignored;
          }
          final windowId = context.popupWindowId;
          if (windowId != null) {
            _popupWindows.hideByWindowId(windowId);
          }
          return KeyEventResult.handled;
        },
        // 面板铺满窗口，不露出原生窗口底色；窗口尺寸由内在尺寸回传驱动。
        child: SizedBox.expand(
          child: CContextMenuPanel(
            key: _panelKey,
            onDismiss: () {
              final windowId = context.popupWindowId;
              if (windowId != null) {
                _popupWindows.hideByWindowId(windowId);
              }
            },
            // 直接实例化面板：条目点击由面板自身回调，不经过浮层定位。
            entries: entries,
          ),
        ),
      ),
    );
  }
}
