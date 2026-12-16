import 'dart:async';

import 'package:clipshare/core/platform/desktop/window/popup_window/popup_window_slot.dart';
import 'package:clipshare/core/platform/desktop/window/popup_window/popup_windows_provider.dart';
import 'package:clipshare/core/settings/quick_bar/quick_bar_config.dart';
import 'package:clipshare/core/settings/quick_bar/quick_bar_config_provider.dart';
import 'package:clipshare/features/history/providers/history_provider.dart';
import 'package:clipshare/features/history/providers/search_provider.dart';
import 'package:clipshare/features/history/widgets/filter/history_filter.dart';
import 'package:clipshare/features/history/widgets/history_multi_selection_controller.dart';
import 'package:clipshare/features/home/utils/quick_bar_filter.dart';
import 'package:clipshare/features/home/utils/quick_bar_visuals.dart';
import 'package:clipshare/l10n/l10n.dart';
import 'package:clipshare/shared/enums/popup_window/popup_kind.dart';
import 'package:clipshare/shared/extensions/context_extension.dart';
import 'package:clipshare/shared/utils/dialog.dart';
import 'package:clipshare_ui/clipshare_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// 桌面历史弹窗外壳：承载定位/搜索双层内容，并在弹窗隐藏时复位页面状态。
class HistoryWindow extends ConsumerStatefulWidget {
  /// 弹窗内容（历史页的搜索层/定位层/过渡层统一由内容区构建）。
  final Widget child;

  /// 与搜索列表共用的多选状态，隐藏弹窗时清理。
  final HistoryMultiSelectionController selectionController;

  /// 搜索列表滚动控制器，隐藏弹窗时复位到顶部。
  final ScrollController scrollController;

  /// 弹窗隐藏时清理定位态的回调。
  final VoidCallback onResetLocator;

  const HistoryWindow({
    super.key,
    required this.child,
    required this.selectionController,
    required this.scrollController,
    required this.onResetLocator,
  });

  @override
  ConsumerState<HistoryWindow> createState() => _HistoryWindowState();
}

class _HistoryWindowState extends ConsumerState<HistoryWindow> {
  /// 上一次观察到的弹窗可见性；用于识别 true→false 的隐藏动作。
  bool _wasVisible = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _wasVisible = _slotOf(ref.read(popupWindowsProvider))?.visible ?? false;
  }

  /// 当前窗口对应的弹窗槽位；窗口未注册或已销毁时返回 null。
  PopupWindowSlot? _slotOf(Map<PopupKind, PopupWindowSlot> slots) {
    final windowId = context.popupWindowId;
    if (windowId == null) {
      return null;
    }
    for (final slot in slots.values) {
      if (slot.window?.id == windowId) {
        return slot;
      }
    }
    return null;
  }

  /// 弹窗隐藏时复位页面：清理残留浮层、滚动位置、搜索/定位状态与多选态。
  void _resetOnHide() {
    if (!mounted) {
      return;
    }
    // 右键菜单是 OverlayEntry，不具备动画关闭的路由语义，直接移除。
    CContextMenuPanel.dismissActiveIn(context);
    final windowId = context.popupWindowId;
    if (windowId != null) {
      // 隐藏窗口内不播放退场动画，直接摘除仍存活的弹窗路由。
      unawaited(dialogManager.closeAllInWindow(windowId, animated: false));
    }
    if (widget.scrollController.hasClients) {
      widget.scrollController.jumpTo(0);
    }
    widget.onResetLocator();
    final searchNotifier = ref.read(searchProvider(windowId).notifier);
    searchNotifier.reset();
    widget.selectionController.clearAndExit();
  }

  @override
  Widget build(BuildContext context) {
    // 弹窗隐藏后立即复位，重开时不再有旧搜索词或残留多选/定位态。
    ref.listen(popupWindowsProvider, (previous, next) {
      final slot = _slotOf(next);
      final visible = slot?.visible ?? false;
      final wasVisible = _wasVisible;
      _wasVisible = visible;
      // 槽位已销毁（应用退出）时不再复位页面。
      if (wasVisible && !visible && slot != null) {
        _resetOnHide();
      }
    });
    return Material(
      type: .transparency,
      child: widget.child,
    );
  }
}

/// 弹窗搜索态内容：工具行、多选数量条、内联快捷栏与列表。
class HistoryPopupSearchContent extends ConsumerWidget {
  final Widget listView;
  final HistoryMultiSelectionController selectionController;
  final VoidCallback onToggleSelection;

  const HistoryPopupSearchContent({
    super.key,
    required this.listView,
    required this.selectionController,
    required this.onToggleSelection,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final windowId = context.popupWindowId;
    final search = ref.watch(searchProvider(windowId));
    final realtimeList = ref.watch(historiesProvider);
    final list = search.searching ? search.list : realtimeList;
    final quickBar = ref.watch(quickBarConfigProvider).value ?? QuickBarConfig.defaults;
    final items = quickBar.normalizedItems();
    final searchNotifier = ref.read(searchProvider(windowId).notifier);
    final sp = context.cSpacings;
    return ListenableBuilder(
      listenable: selectionController,
      builder: (context, child) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: EdgeInsets.fromLTRB(sp.sp4, sp.sp2, sp.sp4, sp.sp2),
              child: HistoryFilter(
                compact: true,
                value: search.filter,
                devices: search.devices,
                tags: search.tags,
                sources: search.sources,
                onChanged: searchNotifier.updateFilter,
                onSearch: searchNotifier.search,
                selectionEnabled: selectionController.enabled,
                onToggleSelection: onToggleSelection,
                showExport: false,
                showLayoutToggle: false,
              ),
            ),
            if (selectionController.enabled)
              Padding(
                padding: EdgeInsets.symmetric(horizontal: sp.sp4, vertical: sp.sp1),
                child: Text(
                  l10n.historySelectedOf(selectionController.selectedCount, list.length),
                  style: TextStyle(fontSize: 12, color: context.appColors.muted),
                ),
              ),
            // 弹窗内类别快捷栏按原型内联在内容流中，横向滚动与渐隐由 CChipRow 处理。
            CChipRow(
              items: quickBarChipItems(context, items),
              selectedKey: activeQuickBarKey(items, search.filter),
              onChanged: (key) {
                final item = quickBarItemByKey(items, key);
                if (item == null) {
                  return;
                }
                final filter = search.filter;
                final next = applyQuickBarItemFilter(filter, item);
                // 条件未变化时不重复查询。
                if (next.toString() == filter.toString()) {
                  return;
                }
                searchNotifier.updateFilter(next);
              },
            ),
            Expanded(child: listView),
          ],
        );
      },
    );
  }
}
