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

/// 桌面历史弹窗内容：工具行、内联类别快捷栏与列表。
///
/// 列表由 [HistoryPage] 构建后传入，保持搜索状态与主窗口共用同一份数据源；
/// 弹窗隐藏时复位搜索、多选与滚动位置，保证下次打开是干净的首屏。
class HistoryWindow extends ConsumerStatefulWidget {
  /// 已按所在窗口构建好的历史列表（或加载占位）。
  final Widget listView;

  /// 与列表共用的多选状态，工具栏按钮与数量条据此展示。
  final HistoryMultiSelectionController selectionController;

  /// 与列表共用的滚动控制器，隐藏时用于复位滚动位置。
  final ScrollController scrollController;

  const HistoryWindow({
    super.key,
    required this.listView,
    required this.selectionController,
    required this.scrollController,
  });

  @override
  ConsumerState<HistoryWindow> createState() => _HistoryWindowState();
}

class _HistoryWindowState extends ConsumerState<HistoryWindow> {
  /// 上一次观察到的弹窗可见性；用于识别 true→false 的隐藏动作。
  bool _wasVisible = false;

  @override
  void initState() {
    super.initState();
    widget.selectionController.addListener(_onSelectionChanged);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _wasVisible = _slotOf(ref.read(popupWindowsProvider))?.visible ?? false;
  }

  @override
  void dispose() {
    widget.selectionController.removeListener(_onSelectionChanged);
    super.dispose();
  }

  void _onSelectionChanged() {
    if (mounted) {
      setState(() {});
    }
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

  /// 弹窗隐藏时复位页面：清理残留浮层、滚动位置、搜索条件与多选态。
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
    final searchNotifier = ref.read(searchProvider(windowId).notifier);
    searchNotifier.reset();
    widget.selectionController.clearAndExit();
  }

  @override
  Widget build(BuildContext context) {
    final windowId = context.popupWindowId;
    final search = ref.watch(searchProvider(windowId));
    final realtimeList = ref.watch(historiesProvider);
    final list = search.searching ? search.list : realtimeList;
    // 弹窗隐藏后立即复位，重开时不再有旧搜索词或残留多选。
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
    final quickBar = ref.watch(quickBarConfigProvider).value ?? QuickBarConfig.defaults;
    final items = quickBar.normalizedItems();
    final searchNotifier = ref.read(searchProvider(windowId).notifier);
    final selectionController = widget.selectionController;
    final sp = context.cSpacings;
    return Material(
      type: .transparency,
      child: Column(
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
              onToggleSelection: _toggleSelection,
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
          Expanded(child: widget.listView),
        ],
      ),
    );
  }

  /// 多选按钮：进入多选或清空选中集退出。
  void _toggleSelection() {
    if (widget.selectionController.enabled) {
      widget.selectionController.clearAndExit();
      return;
    }
    widget.selectionController.enable();
  }
}
