// ignore_for_file: implementation_imports, invalid_use_of_internal_member

import 'package:clipshare/app_window_frame.dart';
import 'package:clipshare/core/platform/desktop/window/popup_window/popup_window_slot.dart';
import 'package:clipshare/core/platform/desktop/window/popup_window/popup_windows_provider.dart';
import 'package:clipshare/features/file_transfer/pages/send_window.dart';
import 'package:clipshare/features/history/pages/history_page.dart';
import 'package:clipshare/features/popup_window/widgets/tray_menu_window.dart';
import 'package:clipshare/l10n/l10n.dart';
import 'package:clipshare/routing/router.dart';
import 'package:clipshare/shared/enums/popup_window/popup_kind.dart';
import 'package:clipshare/shared/utils/toast.dart';
import 'package:clipshare/shared/widgets/base/app_scroll_behavior.dart';
import 'package:clipshare_ui/clipshare_ui.dart';
import 'package:flutter/src/widgets/_window.dart' as fw;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

/// 桌面弹窗窗口宿主。
///
/// 把槽位里的独立视图锚定在主窗口 widget 树的外层，因此弹窗内容可以继承
/// 主窗口的主题、本地化与 ProviderScope；窗口本身是独立视图，各自自带 [MaterialApp]。
class AppWindowsHost extends ConsumerWidget {
  const AppWindowsHost({super.key, required this.child});

  /// 主窗口内容，渲染在宿主所在视图内。
  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final slots = ref.watch(popupWindowsProvider);
    final views = [
      for (final slot in slots.values) _buildWindow(context, slot),
    ];
    return ViewAnchor(
      view: views.isEmpty ? null : ViewCollection(views: views),
      child: child,
    );
  }

  /// 构建单个弹窗视图。
  Widget _buildWindow(BuildContext context, PopupWindowSlot slot) {
    return fw.Window(
      key: ValueKey(slot.kind),
      controller: slot.controller,
      child: _PopupWindowView(
        slot: slot,
        visible: slot.visible,
      ),
    );
  }
}

/// 单个弹窗窗口的应用壳。
///
/// 包含独立 GoRouter、主题与本地化、滚动行为、自绘标题栏及窗口级 toast 作用域与宿主。
class _PopupWindowView extends StatefulWidget {
  const _PopupWindowView({
    required this.slot,
    required this.visible,
  });

  /// 弹窗槽位，提供窗口标题与内容类型。
  final PopupWindowSlot slot;

  /// 窗口当前是否可见；隐藏时复位路由并清空窗口内 toast。
  final bool visible;

  @override
  State<_PopupWindowView> createState() => _PopupWindowViewState();
}

class _PopupWindowViewState extends State<_PopupWindowView> {
  /// 弹窗窗口路由：根路由展示弹窗内容，其余路由与主窗口共用。
  late final GoRouter _router;

  /// 窗口级 toast 控制器，由窗口外壳持有并在隐藏/销毁时清理。
  final _toastController = CToastController();

  @override
  void initState() {
    super.initState();
    _router = createPopupRouter(
      rootBuilder: (context) => _buildContent(widget.slot.kind),
    );
  }

  @override
  void didUpdateWidget(covariant _PopupWindowView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.visible && !widget.visible) {
      _resetOnHide();
    }
  }

  @override
  void dispose() {
    _router.dispose();
    _toastController.dispose();
    super.dispose();
  }

  /// 窗口隐藏时回到根路由并清空 toast。
  void _resetOnHide() {
    // 隐藏发生在构建期间，路由跳转与通知延后到帧结束再执行。
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) {
        return;
      }
      _router.go(popupRootLocation);
      for (final item in List<CToastItem>.of(_toastController.items)) {
        _toastController.finalizeDismiss(item.id);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final locale = Localizations.localeOf(context);
    return TickerMode(
      enabled: widget.visible,
      child: MaterialApp.router(
        debugShowCheckedModeBanner: false,
        theme: theme,
        locale: locale,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        scrollBehavior: const AppScrollBehavior(),
        routerConfig: _router,
        builder: (context, child) {
          // 托盘菜单无标题栏，mesh 背景铺满窗口，菜单面板作为内容铺在背景上；
          // 常规弹窗保留自绘标题栏外壳。
          final content = widget.slot.kind.usesTitleBar
              ? AppWindowFrame(
                  title: widget.slot.title,
                  toastController: _toastController,
                  child: child ?? const SizedBox.shrink(),
                )
              : child ?? const SizedBox.shrink();
          return CBackdropSnapshotBoundary(
            child: ToastScope(
              controller: _toastController,
              child: CMeshBackground(child: content),
            ),
          );
        },
      ),
    );
  }

  /// 各弹窗的内容页。
  Widget _buildContent(PopupKind kind) {
    return switch (kind) {
      .history => const HistoryPage(),
      .send => const SendWindow(),
      .trayMenu => const TrayMenuWindow(),
    };
  }
}
