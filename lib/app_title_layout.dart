import 'package:clipshare/core/constants/platform_constants.dart';
import 'package:clipshare/core/platform/desktop/multi_window/multi_window_args_provider.dart';
import 'package:clipshare/core/platform/desktop/multi_window/multi_window_config_provider.dart';
import 'package:clipshare/core/platform/desktop/window/window_control_provider.dart';
import 'package:clipshare/features/debug/widgets/debug_screen_toggle_button.dart';
import 'package:clipshare/shared/extensions/context_extension.dart';
import 'package:clipshare/shared/widgets/layouts/platform_title_button.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_material_design_icons/flutter_material_design_icons.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:window_manager/window_manager.dart';

class AppTitleBarLayout extends ConsumerWidget {
  final List<Widget> title;
  final Widget child;
  static const double windowsTitleBarHeight = 35;
  static const double defaultTitleBarHeight = 25;

  const AppTitleBarLayout({
    super.key,
    required this.title,
    required this.child,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final windowControl = ref.watch(windowControlProvider);
    final windowControlNotifier = ref.read(windowControlProvider.notifier);
    // 主窗口参数为空；debug 大小屏切换按钮只在主窗口提供，避免改动子窗口尺寸。
    final isMainWindow = ref.watch(multiWindowArgsProvider) == null;
    final titleLayout = Row(children: title);
    Widget body;
    if ((context.isLandscape || !context.isCompactScreen) && isMobile) {
      body = Scaffold(
        backgroundColor: Colors.transparent,
        body: SafeArea(child: child),
      );
    } else {
      body = child;
    }
    return Column(
      children: [
        Visibility(
          visible: isDesktop && !isMacOS,
          child: SizedBox(
            height: AppTitleBarLayout.windowsTitleBarHeight,
            child: Material(
              type: MaterialType.transparency,
              child: Row(
                children: [
                  Expanded(
                    child: GestureDetector(
                      behavior: HitTestBehavior.translucent,
                      onPanStart: (details) {
                        windowManager.startDragging();
                      },
                      onDoubleTap: () {
                        if (windowControl.maxWindow) {
                          windowControlNotifier.unMaximize();
                        } else {
                          windowControlNotifier.maximize();
                        }
                      },
                      child: titleLayout,
                    ),
                  ),
                  Visibility(
                    visible: windowControl.resizable,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        // 仅 debug 主窗口：窗口控制按钮左侧快速切换大小屏。
                        if (kDebugMode && isMainWindow)
                          DebugScreenToggleButton(
                            size: isWindows ? windowsTitleBarHeight : defaultTitleBarHeight,
                          ),
                        Visibility(
                          visible: windowControl.minimizable,
                          child: PlatformTitleButton(
                            onTap: windowControlNotifier.minimize,
                            icon: MdiIcons.minus,
                            size: isWindows ? AppTitleBarLayout.windowsTitleBarHeight : 25,
                          ),
                        ),
                        //最小化与右边的间隔
                        if (isLinux)
                          Visibility(
                            visible: windowControl.minimizable,
                            child: const SizedBox(width: 5),
                          ),
                        Visibility(
                          visible: windowControl.maximizable || windowControl.minimizable,
                          child: PlatformTitleButton(
                            onTap: windowControl.maximizable
                                ? () {
                                    if (windowControl.maxWindow) {
                                      windowControlNotifier.unMaximize();
                                    } else {
                                      windowControlNotifier.maximize();
                                    }
                                  }
                                : null,
                            icon: windowControl.maxWindow && windowControl.maximizable
                                ? MdiIcons.cardMultipleOutline
                                : Icons.check_box_outline_blank,
                            iconColor: windowControl.maximizable ? null : Colors.grey,
                            size: isWindows ? AppTitleBarLayout.windowsTitleBarHeight : 25,
                          ),
                        ),
                        //最大化与右边的间隔
                        if (isLinux)
                          Visibility(
                            visible: windowControl.maximizable || windowControl.minimizable,
                            child: const SizedBox(width: 5),
                          ),
                      ],
                    ),
                  ),
                  _buildPinWidget(ref, windowControl.historyPopupPinned, windowControlNotifier),
                  Visibility(
                    visible: windowControl.closeable,
                    child: PlatformTitleButton(
                      onTap: () => windowControlNotifier.close(true),
                      icon: Icons.close,
                      size: isWindows ? AppTitleBarLayout.windowsTitleBarHeight : 25,
                      hoverColor: isWindows ? Colors.red : null,
                      hoveredIconColor: isWindows ? Colors.white : null,
                    ),
                  ),
                  if (isLinux) const SizedBox(width: 5),
                ],
              ),
            ),
          ),
        ),
        Expanded(child: body),
      ],
    );
  }

  /// 历史子弹窗在开启失焦关闭时显示固定按钮。
  Widget _buildPinWidget(
    WidgetRef ref,
    bool historyPopupPinned,
    WindowControlNotifier windowControlNotifier,
  ) {
    final multiWindowArgs = ref.watch(multiWindowArgsProvider);
    final multiWindowConfig = ref.watch(multiWindowConfigProvider);
    final isHistoryWindow = multiWindowArgs?.tag == .history;
    final showHistoryPopupPin = multiWindowConfig.enabled
        && isHistoryWindow
        && multiWindowConfig.autoClosePopupOnBlur;
    if (!showHistoryPopupPin) {
      return const SizedBox.shrink();
    }
    return PlatformTitleButton(
      onTap: () {
        windowControlNotifier.setHistoryPopupPinned(!historyPopupPinned);
      },
      icon: MdiIcons.pin,
      iconColor: historyPopupPinned ? Colors.blue : Colors.grey,
      size: isWindows ? windowsTitleBarHeight : defaultTitleBarHeight,
    );
  }
}
