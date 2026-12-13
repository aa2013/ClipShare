// ignore_for_file: implementation_imports, invalid_use_of_internal_member

import 'package:clipshare/core/constants/app_constants.dart';
import 'package:clipshare/core/constants/platform_constants.dart';
import 'package:clipshare/core/platform/desktop/window/main_window_provider.dart';
import 'package:clipshare/core/platform/desktop/window/window_control_provider.dart';
import 'package:clipshare/features/debug/widgets/debug_screen_toggle_button.dart';
import 'package:clipshare/shared/extensions/context_extension.dart';
import 'package:clipshare/shared/widgets/layouts/platform_title_button.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/src/widgets/_window.dart' as fw;
import 'package:flutter_material_design_icons/flutter_material_design_icons.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nativeapi_flutter/windowing.dart';

class AppTitle extends StatelessWidget {
  final String title;

  const AppTitle({
    super.key,
    required this.title,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        const SizedBox(width: 5),
        logoImg,
        const SizedBox(width: 5),
        Text(
          title,
          style: const TextStyle(fontSize: 12),
        ),
      ],
    );
  }
}

class AppTitleBarLayout extends ConsumerWidget {
  final Widget title;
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
    // 弹窗内容位于 fw.Window 之下，可据此识别当前窗口；主窗口没有 WindowScope。
    final windowController = fw.WindowScope.maybeOf(context);
    final mainWindow = ref.watch(mainWindowProvider);
    final window = windowController == null ? mainWindow : nativeWindowOf(windowController);
    final windowId = windowController == null ? null : window?.id;
    final windowControl = ref.watch(windowControlProvider(windowId));
    final windowControlNotifier = ref.read(windowControlProvider(windowId).notifier);
    // debug 大小屏切换按钮只在主窗口提供，避免改动弹窗尺寸。
    final isMainWindow = windowController == null;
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
        if (isDesktop)
          SizedBox(
            height: AppTitleBarLayout.windowsTitleBarHeight,
            child: Material(
              type: MaterialType.transparency,
              child: Row(
                children: [
                  Expanded(
                    child: GestureDetector(
                      behavior: HitTestBehavior.translucent,
                      onPanStart: (details) {
                        window?.startDragging();
                      },
                      onDoubleTap: () {
                        if (!windowControl.maximizable) {
                          return;
                        }
                        if (windowControl.maxWindow) {
                          windowControlNotifier.unMaximize();
                        } else {
                          windowControlNotifier.maximize();
                        }
                      },
                      child: title,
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
                          visible: windowControl.maximizable,
                          child: PlatformTitleButton(
                            onTap: () {
                              if (windowControl.maxWindow) {
                                windowControlNotifier.unMaximize();
                              } else {
                                windowControlNotifier.maximize();
                              }
                            },
                            icon: windowControl.maxWindow ? MdiIcons.cardMultipleOutline : Icons.check_box_outline_blank,
                            size: isWindows ? AppTitleBarLayout.windowsTitleBarHeight : 25,
                          ),
                        ),
                        //最大化与右边的间隔
                        if (isLinux)
                          Visibility(
                            visible: windowControl.maximizable,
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
    //todo 临时写死，等待多窗口接入
    final isHistoryWindow = false;
    final autoClosePopupOnBlur = false;
    final enabled = false;
    final showHistoryPopupPin = enabled && isHistoryWindow && autoClosePopupOnBlur;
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
