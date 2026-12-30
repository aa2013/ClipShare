import 'dart:async';
import 'dart:io';

import 'package:clipshare/core/constants/default_settings_constants.dart';
import 'package:clipshare/core/constants/platform_constants.dart';
import 'package:clipshare/core/database/app_database_provider.dart';
import 'package:clipshare/core/database/extensions/history_extension.dart';
import 'package:clipshare/core/database/tables/history.dart';
import 'package:clipshare/core/database/tables/operation_record.dart';
import 'package:clipshare/core/extensions/file_extension.dart';
import 'package:clipshare/core/extensions/history_data_extension.dart';
import 'package:clipshare/core/extensions/paste_window_result_extension.dart';
import 'package:clipshare/core/platform/desktop/window/popup_window/popup_windows_provider.dart';
import 'package:clipshare/core/runtime/snowflake/id_provider.dart';
import 'package:clipshare/core/services/device/local_device_info.dart';
import 'package:clipshare/core/services/device/local_device_info_provider.dart';
import 'package:clipshare/core/services/history/history_event.dart';
import 'package:clipshare/core/services/history/history_sync_provider.dart';
import 'package:clipshare/core/services/transport/message_sync/sync_push_provider.dart';
import 'package:clipshare/core/settings/preference/preference_settings_provider.dart';
import 'package:clipshare/features/history/enums/history_card_menu_action.dart';
import 'package:clipshare/features/history/pages/clipboard_detail_drawer.dart';
import 'package:clipshare/features/history/pages/modify_content_page.dart';
import 'package:clipshare/features/history/providers/history_delete_provider.dart';
import 'package:clipshare/features/history/providers/history_provider.dart';
import 'package:clipshare/features/history/providers/history_script_override_provider.dart';
import 'package:clipshare/features/history/utils/history_card_anchor_registry.dart';
import 'package:clipshare/features/history/utils/history_card_double_tap.dart';
import 'package:clipshare/features/history/utils/history_card_layout.dart';
import 'package:clipshare/features/history/utils/history_ocr_request.dart';
import 'package:clipshare/features/history/widgets/history_detail_sheet.dart';
import 'package:clipshare/features/history/widgets/history_menu.dart';
import 'package:clipshare/features/history/widgets/history_multi_selection_controller.dart';
import 'package:clipshare/features/history/widgets/history_multi_selection_fab.dart';
import 'package:clipshare/features/home/providers/drawer_provider.dart';
import 'package:clipshare/features/segment_words/pages/segment_words_page.dart';
import 'package:clipshare/features/tags/tag_edit_entry.dart';
import 'package:clipshare/l10n/l10n.dart';
import 'package:clipshare/routing/app_routes.dart';
import 'package:clipshare/shared/extensions/context_extension.dart';
import 'package:clipshare/shared/models/dialog_actions.dart';
import 'package:clipshare/shared/models/keyboard_shortcut.dart';
import 'package:clipshare/shared/utils/dialog.dart';
import 'package:clipshare/shared/utils/log.dart';
import 'package:clipshare/shared/utils/snowflake.dart';
import 'package:clipshare/shared/utils/toast.dart';
import 'package:clipshare/shared/widgets/base/custom_keyboard_listener.dart';
import 'package:clipshare/shared/widgets/base/multi_drawer.dart';
import 'package:clipshare_clipboard_listener/clipboard_manager.dart';
import 'package:clipshare_clipboard_listener/enums.dart';
import 'package:clipshare_ui/clipshare_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_expandable_fab/src/expandable_fab.dart';
import 'package:flutter_material_design_icons/flutter_material_design_icons.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_staggered_grid_view/src/widgets/masonry_grid_view.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:open_file_plus/open_file_plus.dart';

import 'card/history_card.dart';

class ClipListView extends ConsumerStatefulWidget {
  final List<History> list;
  final EdgeInsetsGeometry? padding;

  /// 下拉刷新指示器距列表视口顶部的偏移，供顶部被固定浮层占用时避开浮层。
  final double refreshEdgeOffset;

  final RefreshCallback onRefresh;
  /// 滚动到顶后重置页面分页数据。
  final Future<void> Function()? onBackToTop;

  const ClipListView({
    super.key,
    required this.list,
    required this.selectionController,
    this.onLoadMoreData,
    required this.onRefresh,
    this.onBackToTop,
    this.onExport,
    this.grid = false,
    this.padding,
    this.refreshEdgeOffset = 0,
    this.controller,
    this.fabBottomOffset,
    this.itemSpacing,
    this.showLocateAction = false,
    this.showReturnToSearch = false,
    this.returnActionHistoryId,
    this.highlightedHistoryId,
    this.onLocateRequested,
    this.onReturnToSearchRequested,
    this.onReturnActionRequested,
    this.anchorRegistry,
    this.interactionLocked = false,
  });

  /// 多选状态由页面持有，页面工具栏与列表共用。
  final HistoryMultiSelectionController selectionController;

  /// 文本列表是否使用多列布局。
  final bool grid;

  /// 外部持有的滚动控制器；弹窗页面据此在隐藏时复位滚动位置。
  final ScrollController? controller;

  /// 多选 FAB 的底部抬升距离；为空时按小屏底部导航高度抬升。
  final double? fabBottomOffset;

  /// 相邻卡片的垂直间距；为空时小屏取 sp2、其余取 sp3。
  final double? itemSpacing;

  /// 搜索态是否展示卡片定位按钮。
  final bool showLocateAction;

  /// 定位态菜单是否展示「返回搜索结果」。
  final bool showReturnToSearch;

  /// 需要展示卡片返回图标的记录 id，仅定位目标卡片使用。
  final int? returnActionHistoryId;

  /// 需要触发定位高亮的记录 id。
  final int? highlightedHistoryId;

  /// 卡片定位与菜单定位入口。
  final ValueChanged<History>? onLocateRequested;

  /// 菜单返回搜索结果入口。
  final VoidCallback? onReturnToSearchRequested;

  /// 卡片返回图标入口。
  final ValueChanged<History>? onReturnActionRequested;

  /// 卡片与操作按钮的锚点登记表。
  final HistoryCardAnchorRegistry? anchorRegistry;

  /// 过渡动画期间是否停用列表快捷键。
  final bool interactionLocked;

  /// 滚动接近底部时触发的加载更多回调；为空时不由列表滚动触发，由宿主自行处理。
  final Future<void> Function()? onLoadMoreData;

  /// 导出入口，由 HistoryPage 下传；多选导出复用其确认弹窗、进度与分页逻辑。
  final Future Function(FutureOr<List<History>> Function(int lastId) loadDataFunc)? onExport;

  @override
  ConsumerState<ConsumerStatefulWidget> createState() => _ClipListViewState();
}

class _ClipListViewState extends ConsumerState<ClipListView> {
  static const tag = 'ClipListView';

  /// 未传入外部控制器时自建的滚动控制器，仅由本组件负责释放。
  ScrollController? _ownedScrollController;

  /// 复制并粘贴到上一个窗口的防重入标记；粘贴期间忽略重复触发。
  var _isPasting = false;

  /// 剪贴板写入后等待目标窗口可接收粘贴的间隔。
  static const _copyPasteDelay = Duration(milliseconds: 300);

  /// 滚动到距底部不超过该像素数时触发加载更多。
  static const double _loadMoreExtentThreshold = 80.0;

  ScrollController get _scrollController =>
      widget.controller ?? _ownedScrollController!;

  final alwaysScrollPhysics = const AlwaysScrollableScrollPhysics();
  // 防止多选删除尚未完成时被快捷键或 FAB 重复触发。
  var _isDeletingSelectedItems = false;

  /// 当前打开的底部详情面板；离开面板的动作（修改内容、删除）执行前先通过它收起面板。
  DialogController? _detailSheet;

  HistoryMultiSelectionController get _selectionController => widget.selectionController;

  Snowflake get _idGenerator => ref.read(idProvider);

  BaseDeviceInfo get _self => ref.read(localDeviceInfoProvider).requireValue.baseDeviceInfo;

  SyncPushNotifier get _syncPushNotifier => ref.read(syncPushProvider.notifier);

  HistoryDeleteNotifier get _deleteNotifier => ref.read(historyDeleteProvider.notifier);

  bool get selectMode => _selectionController.enabled;

  @override
  void initState() {
    super.initState();
    _selectionController.addListener(_onSelectionChanged);
    if (widget.controller == null) {
      _ownedScrollController = ScrollController();
    }
  }

  void _onSelectionChanged() {
    if (mounted) {
      setState(() {});
    }
  }

  @override
  void didUpdateWidget(covariant ClipListView oldWidget) {
    super.didUpdateWidget(oldWidget);
    _selectionController.removeMissingItems(widget.list);
    if (oldWidget.controller != widget.controller) {
      // 外部控制器切换时只释放自建实例，外部控制器由调用方管理。
      if (widget.controller == null) {
        _ownedScrollController ??= ScrollController();
      } else {
        _ownedScrollController?.dispose();
        _ownedScrollController = null;
      }
    }
  }

  @override
  void dispose() {
    _selectionController.removeListener(_onSelectionChanged);
    _ownedScrollController?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // 弹窗内单击/双击是否触发粘贴跟随偏好；主窗口不读取也不改变点击语义。
    final preferenceSettings = ref.watch(preferenceSettingsProvider).value;
    final clickToPaste = preferenceSettings?.clickToPaste ?? false;
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: CustomKeyboardListener(
        shortcuts: widget.interactionLocked
            ? const []
            : [
                KeyboardShortcut(
                  physicalKeys: {PhysicalKeyboardKey.escape},
                  onTrigger: exitSelectionMode,
                ),
                KeyboardShortcut(
                  physicalKeys: {PhysicalKeyboardKey.delete},
                  onTrigger: showSelectedDeleteDialog,
                ),
              ],
        child: _buildBody(clickToPaste),
      ),
      floatingActionButtonLocation: ExpandableFab.location,
      floatingActionButton: _buildFloatingActionButton(),
    );
  }

  /// 多选扇形 FAB：取消选择、删除、合并复制、导出。
  Widget _buildFloatingActionButton() {
    return HistoryMultiSelectionFab(
      distance: 145,
      // 小屏悬浮导航叠在内容之上，浮动按钮抬到导航上方；
      // 弹窗等没有底部导航的宿主可通过 [ClipListView.fabBottomOffset] 覆盖。
      bottomOffset: widget.fabBottomOffset ??
          (context.isCompactScreen ? context.compactNavContentInset : 0),
      selectMode: selectMode,
      scrollController: _scrollController,
      onBackToTop: widget.onBackToTop,
      actions: [
        HistoryMultiSelectionFabAction(
          onPressed: exitSelectionMode,
          tooltip: '${l10n.deselect} ($selectionExitShortcutLabel)',
          child: const Icon(MdiIcons.cancel),
        ),
        HistoryMultiSelectionFabAction(
          onPressed: showSelectedDeleteDialog,
          tooltip: '${l10n.delete} ($selectionDeleteShortcutLabel)',
          child: const Icon(Icons.delete_forever),
        ),
        HistoryMultiSelectionFabAction(
          onPressed: _selectionController.canMergeCopy ? _copyMergedContent : null,
          tooltip: l10n.copyMergedContent,
          child: const Icon(Icons.content_copy_rounded),
        ),
        HistoryMultiSelectionFabAction(
          onPressed: _selectionController.canMergeCopy && widget.onExport != null
                  ? _exportSelected
                  : null,
          tooltip: l10n.output,
          child: const Icon(MdiIcons.export),
        ),
      ],
    );
  }

  Widget _buildBody(bool clickToPaste) {
    Widget list;
    final slotsEmpty = widget.list.isEmpty;
    if (slotsEmpty) {
      list = Stack(
        children: [
          ListView(),
          CEmpty(text: l10n.emptyData),
        ],
      );
    } else {
      list = _buildList(clickToPaste);
    }

    return PopScope(
      canPop: !selectMode,
      onPopInvokedWithResult: (bool didPop, dynamic result) {
        if (selectMode) {
          exitSelectionMode();
        }
      },
      child: RefreshIndicator(
        onRefresh: widget.onRefresh,
        edgeOffset: widget.refreshEdgeOffset,
        // 列表卡片背后只有 mesh 背景，允许采样预模糊背景；弹层不在该子树内，仍走实时模糊。
        child: CGlassMeshBackdrop(child: list),
      ),
    );
  }

  /// 滚动接近底部时触发加载更多；重复请求与是否还有数据由上层状态守卫。
  bool _onScrollNotification(ScrollNotification notification) {
    final onLoadMoreData = widget.onLoadMoreData;
    if (onLoadMoreData == null || widget.interactionLocked || notification.depth != 0) {
      return false;
    }
    if (notification.metrics.extentAfter <= _loadMoreExtentThreshold) {
      unawaited(onLoadMoreData());
    }
    return false;
  }

  Widget _buildList(bool clickToPaste) {
    return LayoutBuilder(
      builder: (ctx, constraints) {
        final compact = context.isCompactScreen;
        final sp = context.cSpacings;
        // 小屏宽度不足以容纳多列，多列会挤压卡片内容，固定单列
        final count = historyGridColumnCount(
          compact: compact,
          grid: widget.grid,
          maxWidth: constraints.maxWidth,
        );
        // 头部操作钮随平台取紧凑/触控尺寸，卡片高度上限按同一差额补偿，
        // 使两行正文在触控尺寸下仍能完整展示。
        final textCardMaxHeight = historyTextCardHeight(context);
        final itemCount = widget.list.length;
        return NotificationListener<ScrollNotification>(
          onNotification: _onScrollNotification,
          child: MasonryGridView.count(
            crossAxisCount: count,
            // 小屏单列的卡片间距比多列更紧；弹窗等宿主可显式覆盖
            mainAxisSpacing: widget.itemSpacing ?? (compact ? sp.sp2 : sp.sp3),
            padding: widget.padding,
            shrinkWrap: true,
            itemCount: itemCount,
            controller: _scrollController,
            physics: alwaysScrollPhysics,
            itemBuilder: (context, index) {
              final child = _renderItem(index, clickToPaste);
              return Container(
                // 单列没有列间距，卡片直接对齐列表外边距
                padding: EdgeInsets.symmetric(
                  horizontal: compact ? 0 : historyCardMultiColumnGap,
                ),
                constraints: BoxConstraints(
                  maxHeight: textCardMaxHeight,
                  minHeight: historyTextCardMinHeight,
                ),
                child: child,
              );
            },
          ),
        );
      },
    );
  }

  Widget _renderItem(int i, bool clickToPaste) {
    final history = widget.list[i];
    // 弹窗内不打开详情；未开启单击粘贴时由双击触发粘贴，
    // 开启后单击即粘贴，不再挂双击以免单击被判定延迟。
    final popup = !context.isMainWindow;
    final doubleTapMode = resolveHistoryCardDoubleTapMode(
      popup: popup,
      desktopPlatform: isDesktop,
      selectMode: selectMode,
      clickToPaste: clickToPaste,
    );
    final onDoubleTap = switch (doubleTapMode) {
      .none => null,
      .copyAndPaste => () => unawaited(_copyAndPaste(history)),
      .copyOrOpenFile => () => unawaited(_copyOrOpenFileOnDoubleTap(history)),
    };
    final card = HistoryCard(
      key: ValueKey(history.id),
      history: history,
      selected: _selectionController.contains(history),
      selectMode: selectMode,
      onTap: () => onCardTap(history),
      onDoubleTap: onDoubleTap,
      onLongPress: () => onCardLongPress(history),
      onToggleSelected: () => onCardToggleSelected(history),
      onMenuSelected: (action) => onCardMenuSelected(action, history),
      onLocatePressed: widget.showLocateAction
          ? () => widget.onLocateRequested?.call(history)
          : null,
      onReturnPressed: widget.returnActionHistoryId == history.id
          ? () => widget.onReturnActionRequested?.call(history)
          : null,
      actionAnchorKey: widget.anchorRegistry?.actionKey(history.id),
      highlighted: widget.highlightedHistoryId == history.id,
      menuOptions: _menuOptions,
    );
    final cardKey = widget.anchorRegistry?.cardKey(history.id);
    if (cardKey == null) {
      return card;
    }
    return KeyedSubtree(key: cardKey, child: card);
  }

  void onCardTap(History history) {
    if (selectMode) {
      toggleSelect(history);
      return;
    }
    // 弹窗是快速取用入口：不打开详情，按偏好决定单击是否直接粘贴。
    if (!context.isMainWindow) {
      final preferenceSettings = ref.read(preferenceSettingsProvider).value;
      final clickToPaste = preferenceSettings?.clickToPaste ?? false;
      if (clickToPaste) {
        unawaited(_copyAndPaste(history));
      }
      return;
    }
    if (!context.isCompactScreen) {
      _openDetailDrawer(history);
    } else {
      _showDetailBottomSheet(history);
    }
  }

  /// 将临时脚本结果叠加到历史记录，供复制、粘贴等展示内容操作使用。
  History _resolveScriptDisplay(History history) {
    final override = ref.read(historyScriptOverridesProvider)[history.id];
    return applyHistoryScriptOverride(history, override);
  }

  /// 文件记录直接打开，返回是否为文件记录。
  bool _openIfFile(History displayHistory) {
    if (!displayHistory.isFile) {
      return false;
    }
    _openHistoryFile(displayHistory);
    return true;
  }

  /// 打开历史文件记录的本地文件。
  void _openHistoryFile(History history) {
    final file = File(history.content);
    unawaited(OpenFile.open(file.normalizePath));
  }

  /// 移动端主窗口卡片双击：文件记录直接打开，其他可复制内容写入剪贴板并提示结果。
  Future<void> _copyOrOpenFileOnDoubleTap(History history) async {
    final displayHistory = _resolveScriptDisplay(history);
    if (_openIfFile(displayHistory)) {
      return;
    }
    if (!displayHistory.canCopy) {
      return;
    }
    await displayHistory.copyContent(context: context, showFeedback: true);
  }

  /// 复制并粘贴到上一个窗口。
  ///
  /// 文件记录直接打开，不注入粘贴；文本与图片先写剪贴板再发送粘贴快捷键。
  /// 粘贴成功后按偏好隐藏弹窗，失败时提示具体原因。
  Future<void> _copyAndPaste(History history) async {
    if (_isPasting) {
      return;
    }
    final displayHistory = _resolveScriptDisplay(history);
    if (_openIfFile(displayHistory)) {
      return;
    }
    if (!displayHistory.canCopy) {
      return;
    }
    final windowId = context.popupWindowId;
    _isPasting = true;
    try {
      await displayHistory.copyContent();
      // 等待剪贴板写入完成后再注入粘贴，避免目标窗口读到旧内容。
      await Future.delayed(_copyPasteDelay);
      if (!mounted) {
        return;
      }
      final result = await clipboardManager.pasteToPreviousWindow();
      if (!mounted) {
        return;
      }
      if (result != PasteResult.success) {
        toast.warn(context, result.label);
        return;
      }
      if (windowId != null) {
        final popupWindows = ref.read(popupWindowsProvider.notifier);
        popupWindows.hideIfAutoClose(windowId);
      }
    } finally {
      _isPasting = false;
    }
  }

  /// 按当前列表模式生成菜单选项。
  HistoryMenuOptions get _menuOptions => HistoryMenuOptions(
        showLocate: widget.showLocateAction,
        showReturnToSearch: widget.showReturnToSearch,
      );

  /// 当前抽屉宿主绑定的控制器，按抽屉关闭流程做动画出栈。
  MultiDrawerController get _drawerController => ref.read(drawerProvider).controller;

  /// 打开历史详情抽屉；每次打开都从默认宽度开始，避免继承上一次的展开宽度。
  void _openDetailDrawer(History history, {bool modifyMode = false}) {
    final controller = _drawerController;
    final drawerNotifier = ref.read(drawerProvider.notifier);
    drawerNotifier.resetWidth();
    controller.push(
      ClipboardDetailDrawer(
        history: history,
        modifyMode: modifyMode,
        menuOptions: _menuOptions,
        onMenuSelected: onDetailMenuSelected,
      ),
      () {
        drawerNotifier.resetWidth();
        return true;
      },
    );
  }

  /// 以底部面板展示历史详情；关闭请求先播下滑退场，动画结束后弹栈。
  void _showDetailBottomSheet(History history) {
    _detailSheet = dialogManager.sheet(
      context,
      builder: (context, open, onClose) => HistoryDetailSheet(
        history: history,
        open: open,
        onClose: onClose,
        menuOptions: _menuOptions,
        onMenuSelected: onDetailMenuSelected,
      ),
    );
  }

  void onCardLongPress(History history) {
    _enableSelectMode();
    HapticFeedback.mediumImpact();
    _selectionController.toggleItem(history);
  }

  /// 多选模式下按目标项与已有选中项做区间补选。
  void onCardToggleSelected(History history) {
    _enableSelectMode();
    HapticFeedback.mediumImpact();
    _selectionController.selectRange(widget.list, history);
  }

  void toggleSelect(History history) {
    _selectionController.toggleItem(history);
  }

  /// 开启多选模式
  void _enableSelectMode() {
    if (_selectionController.enabled) {
      return;
    }
    _selectionController.enable();
  }

  /// 退出多选模式；快捷键和 FAB 共用该入口
  void exitSelectionMode() {
    if (!selectMode) {
      return;
    }
    _selectionController.clearAndExit();
  }

  ///region menu selected

  void onCardMenuSelected(HistoryCardMenuAction action, History history){
    switch(action){
      case .locate:
        widget.onLocateRequested?.call(history);
        break;
      case .returnToSearch:
        widget.onReturnToSearchRequested?.call();
        break;
      case .top:
        onTopMenuSelected(history);
        break;
      case .segment:
        onSegmentMenuSelected(history);
        break;
      case .copy:
        onCopyMenuSelected(history);
        break;
      case .resync:
        onResyncMenuSelected(history);
        break;
      case .openFile:
        onOpenFileMenuSelected(history);
        break;
      case .openFileFolder:
        onOpenFileFolderMenuSelected(history);
        break;
      case .tagManager:
        onTagManagerMenuSelected(history);
        break;
      case .clearSource:
        break;
      case .ocrText:
        onOcrMenuSelected(history);
        break;
      case .modify:
        onModifyMenuSelected(history);
        break;
      case .delete:
        onDeleteMenuSelected(history);
        break;
    }
  }

  /// 底部面板与详情抽屉「更多」菜单的处理入口：置顶把更新后的记录回传给调用方刷新
  /// 快照；修改内容与删除会离开当前面板，先收起底部面板再执行；其余动作与右键菜单
  /// 同入口。
  Future<History?> onDetailMenuSelected(
    HistoryCardMenuAction action,
    History history,
  ) async {
    if (action == .locate || action == .returnToSearch) {
      await _detailSheet?.close();
      if (!mounted) {
        return null;
      }
      if (context.isMainWindow && !context.isCompactScreen) {
        final controller = _drawerController;
        if (!controller.isEmpty) {
          unawaited(controller.popWithAnimation());
        }
      }
      onCardMenuSelected(action, history);
      return null;
    }
    if (action == .top) {
      return onTopMenuSelected(history);
    }
    if (action == .modify || action == .delete) {
      unawaited(_detailSheet?.close());
    }
    onCardMenuSelected(action, history);
    return null;
  }

  /// 置顶取反，成功时返回更新后的记录，失败返回 null。
  Future<History?> onTopMenuSelected(History history) async {
    final db = await ref.read(appDbProvider.future);
    var id = history.id;
    //置顶取反
    var isTop = !history.top;
    final cnt = await db.historyDao.setTop(id, isTop);
    if (cnt == null || cnt <= 0) {
      return null;
    }
    final updated = history.copyWith(top: isTop);
    var opRecord = newOperationRecord(
      _idGenerator,
      _self,
      .historyTop,
      .update,
      id,
    );
    await db.operationRecordDao.add(opRecord);
    await _syncPushNotifier.pushRecord(opRecord);
    final histories = ref.read(historiesProvider.notifier);
    histories.addDelta(
      HistoryDeltaEvent(
        history: updated,
        operation: .update,
      ),
    );
    return updated;
  }

  Future<void> onSegmentMenuSelected(History history) async {
    // 先确保词典已安装、worker 已初始化，再叠加进入分词页
    final ready = await ensureJiebaSegmentReady(context, ref);
    if (!ready || !mounted) {
      return;
    }
    final displayHistory = _resolveScriptDisplay(history);
    unawaited(
      context.pushNamed(
        AppRoutes.segmentWords.name,
        extra: SegmentWordsRouteArgs(text: displayHistory.content),
      ),
    );
  }

  void onCopyMenuSelected(History history){
    final displayHistory = _resolveScriptDisplay(history);
    displayHistory.copyContent(context: context, showFeedback: true);
  }

  Future<void> onResyncMenuSelected(History history) async {
    final historySyncNotifier = ref.read(historySyncProvider.notifier);
    await historySyncNotifier.resync(history.id);
  }

  void onOpenFileMenuSelected(History history) {
    _openHistoryFile(history);
  }

  Future<void> onOpenFileFolderMenuSelected(History history) async {
    final file = File(history.content);
    final opened = await file.openPath();
    if (!mounted) {
      return;
    }
    if (!opened) {
      toast.warn(context, l10n.openFailed);
    }
  }

  void onTagManagerMenuSelected(History history){
    unawaited(showTagEdit(context, ref, history.id));
  }

  /// 手动文字识别：模型缺失时先弹窗引导，识别进度由卡片指示器展示。
  void onOcrMenuSelected(History history) {
    unawaited(requestHistoryOcr(context, ref, history));
  }

  /// 修改内容：小屏跳转独立编辑页，大屏在详情抽屉内进入编辑态。
  void onModifyMenuSelected(History history) {
    if (context.isCompactScreen) {
      unawaited(
        context.pushNamed(
          AppRoutes.modifyContent.name,
          extra: ModifyContentRouteArgs(history: history),
        ),
      );
      return;
    }
    _openDetailDrawer(history, modifyMode: true);
  }

  /// 删除单条历史
  /// [deleteFile] 连带删除本地文件
  /// [onlyDeleteLocal] 时不产生同步删除记录。
  Future<void> deleteItem(
    History history, {
    bool deleteFile = false,
    bool onlyDeleteLocal = false,
  }) async {
    final loadingDialog = dialogManager.loading(
      context,
      loadingText: l10n.deleting,
    );
    late final bool deleteSuccess;
    try {
      deleteSuccess = await _deleteNotifier.delete(
        history,
        deleteFile: deleteFile,
        onlyDeleteLocal: onlyDeleteLocal,
      );
    } finally {
      await loadingDialog.close();
    }
    if (!mounted) {
      return;
    }
    if (deleteSuccess) {
      toast.success(context, l10n.deleteSuccess);
    } else {
      toast.warn(context, l10n.deletionFailed);
    }
  }

  /// 打开单条删除确认框，可选择是否连带删除文件、是否仅本地删除。
  Future<void> onDeleteMenuSelected(History history) async {
    final onlyDeleteLocal = ValueNotifier(false);
    final canDeleteFile = canDeleteHistoryLocalFile(history, _self.guid);
    await dialogManager.tips(
      context,
      title: l10n.deleteTips,
      text: l10n.clipListDeleteRecordDialogContent,
      actions: DialogActions(
        cancel: const DialogAction(),
        confirm: DialogAction(
          onPressed: () => deleteItem(history, onlyDeleteLocal: onlyDeleteLocal.value),
        ),
        neutral: canDeleteFile
            ? DialogAction(
                text: l10n.deleteWithFiles,
                onPressed: () => deleteItem(
                  history,
                  deleteFile: true,
                  onlyDeleteLocal: onlyDeleteLocal.value,
                ),
              )
            : null,
      ),
      customWidget: _buildOnlyLocalCheckbox(onlyDeleteLocal),
    );
  }

  ///endregion

  /// 打开多选删除确认弹窗；Delete 快捷键与删除 FAB 共用该入口。
  Future<void> showSelectedDeleteDialog() async {
    if (!_selectionController.enabled || _selectionController.selectedItems.isEmpty) {
      return;
    }
    final items = _selectionController.selectedItems.toList();
    final onlyDeleteLocal = ValueNotifier(false);
    // 与单条删除保持一致：仅存在可删本地文件的记录时才提供“连带文件删除”
    final selfDevId = _self.guid;
    final hasFile = items.any((h) => canDeleteHistoryLocalFile(h, selfDevId));
    await dialogManager.tips(
      context,
      text: l10n.multiDeleteAsk(items.length.toString()),
      actions: DialogActions(
        cancel: const DialogAction(),
        confirm: DialogAction(
          onPressed: () => _deleteSelectedItems(items, false, onlyDeleteLocal.value),
        ),
        neutral: hasFile
            ? DialogAction(
                text: l10n.deleteWithFiles,
                onPressed: () => _deleteSelectedItems(items, true, onlyDeleteLocal.value),
              )
            : null,
      ),
      customWidget: _buildOnlyLocalCheckbox(onlyDeleteLocal),
    );
  }

  /// 批量删除选中项：统一用一个加载弹窗，循环内复用删除服务且不再单独提示。
  Future<void> _deleteSelectedItems(
    List<History> items,
    bool deleteFile, [
    bool onlyDeleteLocal = false,
  ]) async {
    if (_isDeletingSelectedItems) {
      return;
    }
    _isDeletingSelectedItems = true;
    final loadingDialog = dialogManager.loading(
      context,
      loadingText: l10n.deleting,
    );
    var failedCount = 0;
    try {
      for (final item in items) {
        final success = await _deleteNotifier.delete(
          item,
          deleteFile: deleteFile,
          onlyDeleteLocal: onlyDeleteLocal,
        );
        if (!success) {
          failedCount++;
        }
      }
      if (!mounted) {
        return;
      }
      // 全部成功才提示完成，否则保留多选模式，避免用户误以为已清除
      if (failedCount == 0) {
        toast.success(context, l10n.deleteCompleted);
        exitSelectionMode();
      } else {
        toast.warn(context, l10n.deletionFailed);
      }
    } catch (err, stack) {
      logger.error(tag, err, stack);
      if (mounted) {
        toast.warn(context, l10n.deletionFailed);
      }
    } finally {
      await loadingDialog.close();
      _isDeletingSelectedItems = false;
    }
  }

  /// 合并选中内容写入剪贴板，成功后退出多选。
  Future<void> _copyMergedContent() async {
    final merged = _selectionController.mergedContent;
    final ok = await clipboardManager.copy(ClipboardContentType.text, merged);
    if (!mounted) {
      return;
    }
    if (ok) {
      toast.success(context, l10n.copySuccess);
      exitSelectionMode();
    } else {
      toast.error(context, l10n.copyFailed);
    }
  }

  /// 导出选中的非文件历史；loadDataFunc 首次返回数据，之后返回空以结束分页。
  Future<void> _exportSelected() async {
    final onExport = widget.onExport;
    if (onExport == null) {
      return;
    }
    var loaded = false;
    await onExport((_) {
      if (loaded) {
        return <History>[];
      }
      loaded = true;
      return _selectionController.selectedItems
          .where((h) => !h.isFile)
          .toList();
    });
    if (mounted) {
      exitSelectionMode();
    }
  }

  /// 构建“仅本地删除”勾选项，单条与多选确认框复用。
  Widget _buildOnlyLocalCheckbox(ValueNotifier<bool> notifier) {
    return ValueListenableBuilder<bool>(
      valueListenable: notifier,
      builder: (context, value, _) => CCheckbox(
        checked: value,
        label: l10n.onlyLocal,
        onChanged: (selected) => notifier.value = selected,
      ),
    );
  }
}
