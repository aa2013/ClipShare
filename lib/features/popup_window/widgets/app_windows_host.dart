// ignore_for_file: implementation_imports, invalid_use_of_internal_member

import 'package:clipshare/app_title_layout.dart';
import 'package:clipshare/core/platform/desktop/window/popup_window/popup_window_slot.dart';
import 'package:clipshare/core/platform/desktop/window/popup_window/popup_windows_provider.dart';
import 'package:clipshare/features/file_transfer/pages/send_window.dart';
import 'package:clipshare/features/history/pages/history_page.dart';
import 'package:clipshare/l10n/l10n.dart';
import 'package:clipshare/shared/enums/popup_window/popup_kind.dart';
import 'package:clipshare_ui/clipshare_ui.dart';
import 'package:flutter/src/widgets/_window.dart' as fw;
import 'package:flutter_riverpod/flutter_riverpod.dart';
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
    final theme = Theme.of(context);
    return fw.Window(
      key: ValueKey(slot.kind),
      controller: slot.controller,
      child: TickerMode(
        enabled: slot.visible,
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: theme,
          locale: Localizations.localeOf(context),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: CMeshBackground(
            child: AppTitleBarLayout(
              title: AppTitle(title: slot.title),
              child: _buildContent(slot.kind),
            ),
          ),
        ),
      ),
    );
  }

  /// 各弹窗的内容页。
  Widget _buildContent(PopupKind kind) {
    return switch (kind) {
      .history => const HistoryPage(),
      .send => const SendWindow(),
    };
  }
}
