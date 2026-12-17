import 'dart:async';
import 'dart:math';
import 'dart:ui' as ui;

import 'package:clipshare/core/database/app_database.dart';
import 'package:clipshare/core/extensions/ref_extension.dart';
import 'package:clipshare/core/services/clipboard/clipboard_source_provider.dart';
import 'package:clipshare/core/services/device/device_provider.dart';
import 'package:clipshare/core/services/tag/tag_provider.dart';
import 'package:clipshare/core/settings/preference/preference_settings_provider.dart';
import 'package:clipshare/core/settings/quick_bar/quick_bar_config.dart';
import 'package:clipshare/core/settings/quick_bar/quick_bar_config_provider.dart';
import 'package:clipshare/features/history/constants/history_locator_constants.dart';
import 'package:clipshare/features/history/models/history_locator_state.dart';
import 'package:clipshare/features/history/pages/history_window.dart';
import 'package:clipshare/features/history/providers/history_export_provider.dart';
import 'package:clipshare/features/history/providers/history_locator_provider.dart';
import 'package:clipshare/features/history/providers/history_provider.dart';
import 'package:clipshare/features/history/providers/search_provider.dart';
import 'package:clipshare/features/history/utils/history_card_anchor_registry.dart';
import 'package:clipshare/features/history/utils/history_card_layout.dart';
import 'package:clipshare/features/history/utils/history_locator_layout.dart';
import 'package:clipshare/features/history/widgets/filter/history_filter.dart';
import 'package:clipshare/features/history/widgets/history_list_view.dart';
import 'package:clipshare/features/history/widgets/history_multi_selection_controller.dart';
import 'package:clipshare/features/history/widgets/locator/history_locator_header.dart';
import 'package:clipshare/features/history/widgets/locator/history_locator_list_view.dart';
import 'package:clipshare/features/history/widgets/locator/history_locator_stage.dart';
import 'package:clipshare/features/history/widgets/locator/history_reveal_clip.dart';
import 'package:clipshare/features/history/widgets/locator/history_reveal_overlay.dart';
import 'package:clipshare/features/home/utils/quick_bar_filter.dart';
import 'package:clipshare/features/home/utils/quick_bar_visuals.dart';
import 'package:clipshare/l10n/l10n.dart';
import 'package:clipshare/shared/constants/ui_constants.dart';
import 'package:clipshare/shared/extensions/context_extension.dart';
import 'package:clipshare/shared/utils/log.dart';
import 'package:clipshare/shared/utils/toast.dart';
import 'package:clipshare/shared/widgets/app_bar_back_button.dart';
import 'package:clipshare/shared/widgets/loading/loading.dart';
import 'package:clipshare_ui/clipshare_ui.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// 历史页在搜索态与定位态之间切换的过渡阶段。
enum _HistoryTransitionPhase {
  idle,
  forwardRevealing,
  forwardWaiting,
  forwardSettling,
  locating,
  reverseRevealing,
  reverseSettling,
  directSettling,
}

class HistoryPage extends ConsumerStatefulWidget {
  /// 小屏快捷浮层玻璃面板的 key，供布局测试定位。
  static const quickBarPanelKey = Key('history-quick-bar-panel');

  const HistoryPage({super.key});

  @override
  ConsumerState<HistoryPage> createState() => _HistoryPageState();
}

class _HistoryPageState extends ConsumerState<HistoryPage>
    with TickerProviderStateMixin {
  static const _tag = 'HistoryPage';

  /// 小屏快捷浮层的固定高度；列表顶部按同一高度预留，保证首屏首卡不被遮挡。
  static const _quickBarOverlayHeight = 36.0;

  /// 小屏多选数量条玻璃胶囊的高度；与快捷 chip 胶囊同高，列表顶部按同一高度预留。
  static const _selectionCountPillHeight = 28.0;

  /// 快捷 chip 的垂直内边距；与文字行高共同决定胶囊高度。
  static const _quickBarChipVerticalPadding = 6.0;

  /// 缺少卡片矩形时舞台目标卡的兜底宽度上限。
  static const _fallbackStageCardMaxWidth = 360.0;

  /// 缺少卡片矩形时舞台目标卡的兜底最小宽度。
  static const _fallbackStageCardMinWidth = 160.0;

  /// 缺少卡片矩形时舞台相对内容区的水平留白。
  static const _fallbackStageHorizontalPadding = 32.0;

  /// 定位层真实列表的稳定键，避免结算前后子树位置变化导致列表重建。
  static const _locateRealLayerKey = ValueKey('history-locate-real-layer');

  /// 定位层揭示舞台的稳定键。
  static const _locateStageLayerKey = ValueKey('history-locate-stage-layer');

  final _selectionController = HistoryMultiSelectionController();
  final _locateSelectionController = HistoryMultiSelectionController();

  /// 搜索列表滚动控制器；弹窗隐藏时由 HistoryWindow 复位到顶部。
  final _scrollController = ScrollController();

  final _searchAnchorRegistry = HistoryCardAnchorRegistry();
  final _locateAnchorRegistry = HistoryCardAnchorRegistry();
  final _contentBoundaryKey = GlobalKey();

  /// 搜索列表 key，用于读取实际列表宽度以计算当前列数。
  final _searchListKey = GlobalKey();

  late final AnimationController _rippleController;
  late final AnimationController _settleController;

  var _grid = true;
  var _phase = _HistoryTransitionPhase.idle;
  var _locked = false;
  var _transitionBusy = false;
  var _transitionToken = 0;
  var _stageVisible = false;
  var _preparingSettle = false;
  var _returnIconVisible = false;
  var _snapshotInsideCircle = false;

  /// 当前覆盖层使用的旧视图快照。
  ui.Image? _snapshot;

  /// 涟漪圆心，相对内容区。
  Offset _origin = Offset.zero;

  /// 正向舞台目标卡的固定矩形，相对内容区。
  Rect? _stageTargetRect;

  /// 舞台网格列数与目标所在列，与搜索列表构图一致。
  var _stageColumns = 1;
  var _stageTargetColumn = 0;

  /// 反向揭示期间搜索列表的临时位移，用于对齐目标卡。
  Offset _searchLayerOffset = Offset.zero;

  /// 结算开始时列表的临时位移，动画结束后归零。
  Offset _settleFromOffset = Offset.zero;

  int? _highlightedHistoryId;
  Timer? _highlightTimer;
  HistoryLocatorNotifier? _boundLocatorNotifier;

  @override
  void initState() {
    super.initState();
    _selectionController.addListener(_onSelectionChanged);
    _locateSelectionController.addListener(_onLocateSelectionChanged);
    _rippleController = AnimationController(vsync: this)
      ..addStatusListener(_onRippleStatus);
    _settleController = AnimationController(vsync: this)
      ..addStatusListener(_onSettleStatus);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final notifier = ref.read(
      historyLocatorProvider(context.popupWindowId).notifier,
    );
    if (_boundLocatorNotifier != notifier) {
      _boundLocatorNotifier?.bindExitHandler(null);
      notifier.bindExitHandler(_returnToSearchDirect);
      _boundLocatorNotifier = notifier;
    }
  }

  @override
  void dispose() {
    _boundLocatorNotifier?.bindExitHandler(null);
    _highlightTimer?.cancel();
    _disposeSnapshot();
    _rippleController.dispose();
    _settleController.dispose();
    _selectionController.removeListener(_onSelectionChanged);
    _locateSelectionController.removeListener(_onLocateSelectionChanged);
    _selectionController.dispose();
    _locateSelectionController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _onSelectionChanged() {
    if (mounted) {
      setState(() {});
    }
  }

  void _onLocateSelectionChanged() {
    if (mounted) {
      setState(() {});
    }
  }

  void _toggleSelection() {
    if (_selectionController.enabled) {
      _selectionController.clearAndExit();
      return;
    }
    _selectionController.enable();
  }

  void _toggleLocateSelection() {
    if (_locked) {
      return;
    }
    if (_locateSelectionController.enabled) {
      _locateSelectionController.clearAndExit();
      return;
    }
    _locateSelectionController.enable();
  }

  void _toggleLayout() {
    setState(() => _grid = !_grid);
  }

  bool get _searchPainted {
    switch (_phase) {
      case _HistoryTransitionPhase.idle:
      case _HistoryTransitionPhase.reverseRevealing:
      case _HistoryTransitionPhase.reverseSettling:
      case _HistoryTransitionPhase.directSettling:
        return true;
      default:
        return false;
    }
  }

  bool get _locatePainted {
    switch (_phase) {
      case _HistoryTransitionPhase.forwardRevealing:
      case _HistoryTransitionPhase.forwardWaiting:
      case _HistoryTransitionPhase.forwardSettling:
      case _HistoryTransitionPhase.locating:
        return true;
      default:
        return false;
    }
  }

  bool get _showRevealOverlay {
    return _phase == _HistoryTransitionPhase.forwardRevealing ||
        _phase == _HistoryTransitionPhase.forwardWaiting ||
        _phase == _HistoryTransitionPhase.reverseRevealing;
  }

  @override
  Widget build(BuildContext context) {
    // 弹窗与主窗口共享 ProviderScope，搜索/定位状态按所在窗口隔离。
    final windowId = context.popupWindowId;
    final search = ref.watch(searchProvider(windowId));
    final searchNotifier = ref.read(searchProvider(windowId).notifier);
    final locatorState = ref.watch(historyLocatorProvider(windowId));

    //设备/标签/来源变化时刷新筛选数据源；新复制的来源需随 addOrUpdate 同步进筛选候选
    ref.listen(deviceProvider, (_, __) => searchNotifier.loadCondition());
    ref.listen(tagProvider, (_, __) => searchNotifier.loadCondition());
    ref.listen(clipboardSourceProvider, (_, __) => searchNotifier.loadCondition());

    //搜索态展示搜索结果，否则展示实时历史流
    final realtimeList = ref.watch(historiesProvider);
    final list = search.searching ? search.list : realtimeList;
    final layered = _buildLayeredContent(
      context,
      search: search,
      searchList: list,
      locatorState: locatorState,
    );

    if (!context.isMainWindow) {
      return HistoryWindow(
        selectionController: _selectionController,
        scrollController: _scrollController,
        onResetLocator: _resetLocatorOnHide,
        child: layered,
      );
    }
    return layered;
  }

  /// 构建搜索层、定位层与切换覆盖层共用的内容区根节点。
  Widget _buildLayeredContent(
    BuildContext context, {
    required SearchState search,
    required List<History> searchList,
    required HistoryLocatorState locatorState,
  }) {
    final searchPainted = _searchPainted;
    final locatePainted = _locatePainted;
    return PopScope(
      canPop: _phase == _HistoryTransitionPhase.idle && !_locked,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop || _locked) {
          return;
        }
        // 多选态下的返回先由列表自身的 PopScope 退出多选。
        if (_phase == _HistoryTransitionPhase.locating &&
            !_locateSelectionController.enabled) {
          _returnToSearchDirect();
        }
      },
      child: RepaintBoundary(
        key: _contentBoundaryKey,
        child: AbsorbPointer(
          absorbing: _locked,
          child: Stack(
            fit: StackFit.expand,
            children: [
              Offstage(
                offstage: !searchPainted,
                child: HistoryRevealProgressClip(
                  animation: _rippleController,
                  center: _origin,
                  inside: false,
                  reverse: true,
                  enabled: _phase == _HistoryTransitionPhase.reverseRevealing,
                  child: _buildSearchLayer(context, search, searchList),
                ),
              ),
              if (locatePainted)
                HistoryRevealProgressClip(
                  animation: _rippleController,
                  center: _origin,
                  inside: true,
                  reverse: false,
                  enabled: _phase == _HistoryTransitionPhase.forwardRevealing &&
                      _snapshot != null,
                  child: _buildLocateLayer(context, locatorState),
                ),
              if (_showRevealOverlay) Positioned.fill(child: _buildRevealOverlay(context)),
            ],
          ),
        ),
      ),
    );
  }

  /// 构建搜索态页面内容，搜索层在定位态保持挂载以保留筛选与滚动状态。
  Widget _buildSearchLayer(
    BuildContext context,
    SearchState search,
    List<History> list,
  ) {
    final listView = _buildSearchList(context, search, list);
    if (!context.isMainWindow) {
      return HistoryPopupSearchContent(
        listView: listView,
        selectionController: _selectionController,
        onToggleSelection: _toggleSelection,
      );
    }
    final compact = context.isCompactScreen;
    if (compact) {
      return _buildCompactList(search, listView, list.length);
    }
    return _buildWideList(context, search, listView, list.length);
  }

  ///构建小屏历史页面
  Widget _buildCompactList(SearchState search, Widget listView, int length) {
    final windowId = context.popupWindowId;
    // 浮层与列表形成栈布局：浮层固定在页顶，列表内容从浮层下方滚动穿过。
    final searchNotifier = ref.read(searchProvider(windowId).notifier);
    // 小屏类别快捷区与宽屏侧栏共用同一快捷栏配置；加载中先按默认条目呈现。
    final quickBar = ref.watch(quickBarConfigProvider).value ?? QuickBarConfig.defaults;
    return Stack(
      children: [
        Positioned.fill(child: listView),
        Positioned(
          left: 0,
          right: 0,
          top: 0,
          child: _buildQuickBarOverlay(
            context,
            quickBar,
            search,
            searchNotifier,
            length,
          ),
        ),
      ],
    );
  }

  ///构建大屏历史页面
  Widget _buildWideList(BuildContext context, SearchState search, Widget listView, int length) {
    final sp = context.cSpacings;
    final windowId = context.popupWindowId;
    final searchNotifier = ref.read(searchProvider(windowId).notifier);
    return Padding(
      padding: EdgeInsets.fromLTRB(sp.sp5, sp.sp4, sp.sp5, sp.sp4),
      child: Column(
        spacing: sp.sp2,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _buildHeader(context, search, searchNotifier),
          if (_selectionController.enabled) _buildSelectionCount(context, length),
          Expanded(child: listView),
        ],
      ),
    );
  }

  /// 构建搜索态列表，并在反向过渡期间对列表施加临时对齐位移。
  Widget _buildSearchList(
    BuildContext context,
    SearchState search,
    List<History> list,
  ) {
    final popup = !context.isMainWindow;
    final compact = context.isCompactScreen;
    final sp = context.cSpacings;
    final selectionEnabled = _selectionController.enabled;
    // 小屏快捷浮层叠在列表上方，列表顶部预留同等高度，滚动时卡片从浮层下方穿过；
    // 弹窗没有浮层，不预留该高度。
    final quickBarReservedTop = compact && !popup
        ? _quickBarReservedTop(context, selecting: selectionEnabled)
        : 0.0;
    // 小屏卡片与浮层左右同宽，底部让出悬浮导航；弹窗没有底部导航与浮层，
    // 工具行和快捷栏已在列表外占据空间，按普通页边距留白。
    EdgeInsets padding;
    if (popup) {
      padding = EdgeInsets.fromLTRB(sp.sp4, sp.sp2, sp.sp4, sp.sp6);
    } else if (compact) {
      padding = EdgeInsets.fromLTRB(
        sp.sp4,
        quickBarReservedTop,
        sp.sp4,
        context.compactNavContentInset,
      );
    } else {
      padding = const EdgeInsets.only(right: 2);
    }
    //用户主动查询期间用加载动画占位，避免列表闪烁
    final loading = search.searching && search.loading;
    if (loading) {
      return const Loading();
    }
    final windowId = context.popupWindowId;
    final historiesNotifier = ref.read(historiesProvider.notifier);
    final exportNotifier = ref.read(historyExportProvider.notifier);
    final searchNotifier = ref.read(searchProvider(windowId).notifier);
    final listView = ClipListView(
      key: _searchListKey,
      list: list,
      selectionController: _selectionController,
      grid: _grid,
      controller: _scrollController,
      padding: padding,
      refreshEdgeOffset: quickBarReservedTop,
      // 弹窗没有底部导航，FAB 不再上抬；卡片间距按原型取 sp3。
      fabBottomOffset: popup ? 0 : null,
      itemSpacing: popup ? sp.sp3 : null,
      onExport: (loadDataFunc) => exportNotifier.export(context, loadDataFunc),
      onLoadMoreData: () async {
        if (search.searching) {
          await searchNotifier.loadMore();
        } else {
          await historiesNotifier.loadMore();
        }
      },
      onRefresh: () async {
        if (search.searching) {
          await searchNotifier.refresh();
        } else {
          await historiesNotifier.refresh();
        }
      },
      onBackToTop: () async {
        if (search.searching) {
          await searchNotifier.trimToFirstPage();
        } else {
          await historiesNotifier.trimToFirstPage();
        }
      },
      showLocateAction: search.searching,
      onLocateRequested: _startLocate,
      anchorRegistry: _searchAnchorRegistry,
      interactionLocked: _locked,
    );
    return _wrapSearchListOffset(context, listView);
  }

  /// 反向揭示/结算期间只位移列表内容，筛选头部保持原位。
  ///
  /// 包装层级始终一致，避免相位切换时列表被卸载重建而丢失滚动位置。
  Widget _wrapSearchListOffset(BuildContext context, Widget listView) {
    return ClipRect(
      child: AnimatedBuilder(
        animation: _settleController,
        builder: (context, child) {
          final Offset offset;
          if (_phase == _HistoryTransitionPhase.reverseRevealing) {
            offset = _searchLayerOffset;
          } else if (_phase == _HistoryTransitionPhase.reverseSettling ||
              _phase == _HistoryTransitionPhase.directSettling) {
            offset = _settleFromOffset * (1 - _settleController.value);
          } else {
            offset = Offset.zero;
          }
          return Transform.translate(
            offset: offset,
            child: child,
          );
        },
        child: listView,
      ),
    );
  }

  /// 构建定位层：揭示阶段展示带页面框架的锚定舞台，结算起挂载真实定位列表并保持其子树稳定。
  Widget _buildLocateLayer(
    BuildContext context,
    HistoryLocatorState locatorState,
  ) {
    final stageRect = _stageTargetRect;
    final stageVisible = _stageVisible;
    final preparingSettle = _preparingSettle;
    final showReal = preparingSettle || !stageVisible;
    final showStage = stageVisible && stageRect != null;
    if (!showReal && !showStage) {
      return const SizedBox.shrink();
    }
    final settleOffset = _phase == _HistoryTransitionPhase.forwardSettling
        ? _settleFromOffset
        : null;
    return Stack(
      fit: StackFit.expand,
      children: [
        if (showReal)
          KeyedSubtree(
            key: _locateRealLayerKey,
            child: Opacity(
              opacity: preparingSettle ? 0 : 1,
              child: IgnorePointer(
                ignoring: preparingSettle,
                child: _buildLocateLayout(
                  context,
                  locatorState,
                  settleOffset: settleOffset,
                ),
              ),
            ),
          ),
        if (showStage)
          KeyedSubtree(
            key: _locateStageLayerKey,
            child: _buildLocateLayout(
              context,
              locatorState,
              settleOffset: null,
              stage: true,
            ),
          ),
      ],
    );
  }

  /// 定位态列表与目标卡片的垂直间距，与对应搜索列表保持一致。
  double _stageSpacing(BuildContext context) {
    final sp = context.cSpacings;
    if (!context.isMainWindow) {
      return sp.sp3;
    }
    return context.isCompactScreen ? sp.sp2 : sp.sp3;
  }

  /// 构建定位态页面布局：大屏头部内嵌，小屏使用顶部 AppBar，弹窗按宽度适配。
  ///
  /// [stage] 为 true 时在列表区域展示揭示舞台，页面头部等框架与定位态保持一致。
  Widget _buildLocateLayout(
    BuildContext context,
    HistoryLocatorState state, {
    required Offset? settleOffset,
    bool stage = false,
  }) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final contentHeight = constraints.maxHeight;
        final popup = !context.isMainWindow;
        final compact = context.isCompactScreen;
        final sp = context.cSpacings;
        final selectionCount = _locateSelectionController.enabled
            ? _buildLocateSelectionCount(context, state.list.length)
            : null;

        /// 列表区域：真实定位态挂载定位列表，揭示阶段按视口偏移换算目标矩形展示舞台。
        Widget buildListArea(EdgeInsets outerPadding) {
          if (!stage) {
            return _wrapLocateSettleOffset(
              context,
              _buildLocateList(context, state),
              settleOffset,
            );
          }
          final targetRect = _stageTargetRect;
          if (targetRect == null) {
            return const SizedBox.shrink();
          }
          return LayoutBuilder(
            builder: (context, viewportConstraints) {
              final viewportTop = contentHeight -
                  outerPadding.bottom -
                  viewportConstraints.maxHeight;
              final localTargetRect = targetRect.translate(
                -outerPadding.left,
                -viewportTop,
              );
              return HistoryLocatorStage(
                state: state,
                targetRect: localTargetRect,
                spacing: _stageSpacing(context),
                columns: _stageColumns,
                targetColumn: _stageTargetColumn,
              );
            },
          );
        }

        if (popup) {
          if (compact) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                CAppBar(
                  primary: false,
                  title: l10n.historyLocateTitle,
                  showBrandLogo: false,
                  leading: AppBarBackButton(onPressed: _returnToSearchDirect),
                  trailing: CIconButton(
                    size: .sm,
                    icon: const Icon(Icons.checklist),
                    tooltip: l10n.multiSelect,
                    selected: _locateSelectionController.enabled,
                    onPressed: _toggleLocateSelection,
                  ),
                ),
                if (selectionCount != null)
                  Padding(
                    padding: EdgeInsets.symmetric(
                      horizontal: sp.sp4,
                      vertical: sp.sp1,
                    ),
                    child: selectionCount,
                  ),
                Expanded(child: buildListArea(EdgeInsets.zero)),
              ],
            );
          }
          final padding = EdgeInsets.fromLTRB(
            sp.sp4,
            sp.sp2,
            sp.sp4,
            sp.sp2,
          );
          return Padding(
            padding: padding,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: sp.sp2,
              children: [
                HistoryLocatorHeader(
                  onBack: _returnToSearchDirect,
                  selectionEnabled: _locateSelectionController.enabled,
                  onToggleSelection: _toggleLocateSelection,
                ),
                if (selectionCount != null) selectionCount,
                Expanded(child: buildListArea(padding)),
              ],
            ),
          );
        }
        if (compact) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (selectionCount != null)
                Padding(
                  padding: EdgeInsets.fromLTRB(sp.sp4, sp.sp2, sp.sp4, 0),
                  child: selectionCount,
                ),
              Expanded(child: buildListArea(EdgeInsets.zero)),
            ],
          );
        }
        final padding = EdgeInsets.fromLTRB(
          sp.sp5,
          sp.sp4,
          sp.sp5,
          sp.sp4,
        );
        return Padding(
          padding: padding,
          child: Column(
            spacing: sp.sp2,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              HistoryLocatorHeader(
                onBack: _returnToSearchDirect,
                selectionEnabled: _locateSelectionController.enabled,
                onToggleSelection: _toggleLocateSelection,
              ),
              if (selectionCount != null) selectionCount,
              Expanded(child: buildListArea(padding)),
            ],
          ),
        );
      },
    );
  }

  /// 结算阶段只位移定位列表，标题栏保持固定。
  ///
  /// 始终保留相同包装层级，避免结算前后切换时定位列表状态与滚动位置被重建。
  Widget _wrapLocateSettleOffset(
    BuildContext context,
    Widget listView,
    Offset? settleOffset,
  ) {
    final fromOffset = settleOffset ?? Offset.zero;
    return ClipRect(
      child: AnimatedBuilder(
        animation: _settleController,
        builder: (context, child) {
          final offset = fromOffset * (1 - _settleController.value);
          return Transform.translate(
            offset: offset,
            child: child,
          );
        },
        child: listView,
      ),
    );
  }

  /// 构建定位态历史列表并接入原始时间线分页、返回入口与多选导出。
  Widget _buildLocateList(
    BuildContext context,
    HistoryLocatorState state,
  ) {
    final popup = !context.isMainWindow;
    final compact = context.isCompactScreen;
    final sp = context.cSpacings;
    final EdgeInsets padding;
    final double? itemSpacing;
    final double? fabBottomOffset;
    if (popup) {
      padding = EdgeInsets.fromLTRB(sp.sp4, sp.sp2, sp.sp4, sp.sp6);
      itemSpacing = sp.sp3;
      fabBottomOffset = 0;
    } else if (compact) {
      padding = EdgeInsets.fromLTRB(
        sp.sp4,
        sp.sp4,
        sp.sp4,
        context.compactNavContentInset,
      );
      itemSpacing = null;
      fabBottomOffset = null;
    } else {
      padding = const EdgeInsets.only(right: 2);
      itemSpacing = null;
      fabBottomOffset = null;
    }
    final windowId = context.popupWindowId;
    final locatorNotifier = ref.read(historyLocatorProvider(windowId).notifier);
    final exportNotifier = ref.read(historyExportProvider.notifier);
    return HistoryLocatorListView(
      state: state,
      selectionController: _locateSelectionController,
      anchorRegistry: _locateAnchorRegistry,
      alignTargetRect: _stageTargetRect,
      contentBoundaryKey: _contentBoundaryKey,
      onAligned: _handleLocateAligned,
      grid: _grid,
      padding: padding,
      itemSpacing: itemSpacing,
      fabBottomOffset: fabBottomOffset,
      interactionLocked: _locked,
      showReturnAction: _returnIconVisible,
      highlightedHistoryId: _highlightedHistoryId,
      onReturnActionRequested: _startReverseRipple,
      onReturnToSearchRequested: _returnToSearchDirect,
      onLoadNewer: locatorNotifier.loadNewer,
      onLoadOlder: locatorNotifier.loadOlder,
      onRefresh: () async {},
      onExport: (loadDataFunc) => exportNotifier.export(context, loadDataFunc),
    );
  }

  /// 定位态多选数量条。
  Widget _buildLocateSelectionCount(BuildContext context, int loaded) {
    final colors = context.appColors;
    return Text(
      l10n.historySelectedOf(_locateSelectionController.selectedCount, loaded),
      style: TextStyle(fontSize: 13, color: colors.muted),
    );
  }

  /// 构建圆形涟漪过渡覆盖层。
  Widget _buildRevealOverlay(BuildContext context) {
    return AnimatedBuilder(
      animation: _rippleController,
      builder: (context, child) {
        return HistoryRevealOverlay(
          snapshot: _snapshot,
          snapshotInsideCircle: _snapshotInsideCircle,
          origin: _origin,
          progress: _rippleController.value,
          reverse: _phase == _HistoryTransitionPhase.reverseRevealing,
          isDark: context.isDarkMode,
        );
      },
    );
  }

  /// 捕获当前内容区快照，失败时返回 null。
  Future<ui.Image?> _captureSnapshot() async {
    final renderObject = _contentBoundaryKey.currentContext?.findRenderObject();
    if (renderObject is! RenderRepaintBoundary) {
      return null;
    }
    try {
      final dpr = MediaQuery.devicePixelRatioOf(context);
      return await renderObject.toImage(pixelRatio: dpr);
    } catch (err, stack) {
      logger.error(_tag, err, stack);
      return null;
    }
  }

  void _disposeSnapshot() {
    final snapshot = _snapshot;
    _snapshot = null;
    snapshot?.dispose();
  }

  void _cancelHighlight() {
    _highlightTimer?.cancel();
    _highlightTimer = null;
    _highlightedHistoryId = null;
  }

  /// 将锚点信息转换为可用的舞台目标矩形。
  Rect _resolveStageTargetRect(
    HistoryAnchorInfo? anchor,
    Size boundarySize,
  ) {
    final cardRect = anchor?.cardRect;
    if (cardRect != null && cardRect.width > 0 && cardRect.height > 0) {
      return cardRect;
    }
    final fallbackCenter = anchor?.origin ??
        Offset(boundarySize.width / 2, boundarySize.height / 2);
    final maxWidth = max(
      _fallbackStageCardMinWidth,
      boundarySize.width - _fallbackStageHorizontalPadding,
    );
    final cardWidth = min(_fallbackStageCardMaxWidth, maxWidth);
    final cardHeight = historyTextCardHeight(context);
    return Rect.fromCenter(
      center: fallbackCenter,
      width: cardWidth,
      height: cardHeight,
    );
  }

  /// 开始正向定位：校验目标、截图并与数据加载并行，随后播放揭示动画。
  Future<void> _startLocate(History target) async {
    if (!mounted || _transitionBusy || _phase != _HistoryTransitionPhase.idle) {
      return;
    }
    final windowId = context.popupWindowId;
    final locatorState = ref.read(historyLocatorProvider(windowId));
    if (locatorState.active) {
      return;
    }
    final boundaryBox = _contentBoundaryKey.currentContext?.findRenderObject()
        as RenderBox?;
    final anchor = _searchAnchorRegistry.measure(
      target.id,
      boundaryKey: _contentBoundaryKey,
    );
    final boundarySize = boundaryBox?.size ?? Size.zero;
    final origin = anchor?.origin ??
        Offset(boundarySize.width / 2, boundarySize.height / 2);
    final stageRect = _resolveStageTargetRect(anchor, boundarySize);
    final locatorNotifier = ref.read(
      historyLocatorProvider(windowId).notifier,
    );

    // 首批窗口按当前列数与目标在搜索结果中的网格列对齐，保持目标相对位置不变。
    final searchState = ref.read(searchProvider(windowId));
    final searchIndex = searchState.searching
        ? searchState.list.indexWhere((item) => item.id == target.id)
        : -1;
    final searchListBox = _searchListKey.currentContext?.findRenderObject()
        as RenderBox?;
    final searchListWidth = searchListBox != null && searchListBox.hasSize
        ? searchListBox.size.width
        : boundarySize.width;
    final columns = historyGridColumnCount(
      compact: context.isCompactScreen,
      grid: _grid,
      maxWidth: searchListWidth,
    );
    final targetColumn = searchIndex < 0 ? 0 : searchIndex % columns;
    _stageColumns = columns;
    _stageTargetColumn = targetColumn;
    final window = historyLocatorInitialWindow(
      baseCount: historyLocatorPageSize,
      columns: columns,
      targetColumn: targetColumn,
    );

    _transitionBusy = true;
    _locked = true;
    final token = ++_transitionToken;
    setState(() {});

    final captureFuture = _captureSnapshot();
    final activateFuture = locatorNotifier.activate(
      target,
      newerCount: window.newer,
      olderCount: window.older,
    );
    ui.Image? image;
    var exists = false;
    try {
      image = await captureFuture;
      exists = await activateFuture;
    } catch (err, stack) {
      logger.error(_tag, err, stack);
    }
    if (!mounted || token != _transitionToken) {
      image?.dispose();
      return;
    }
    if (!exists) {
      image?.dispose();
      _transitionBusy = false;
      _locked = false;
      setState(() {});
      toast.warn(context, l10n.historyRecordNotFound);
      return;
    }
    _origin = origin;
    _stageTargetRect = stageRect;
    _snapshot = image;
    _snapshotInsideCircle = false;
    _returnIconVisible = false;
    _stageVisible = true;
    _preparingSettle = false;
    _phase = _HistoryTransitionPhase.forwardRevealing;
    locatorNotifier.setPresented(true);
    _rippleController.duration = historyLocatorRevealDuration;
    setState(() {});
    _rippleController.forward(from: 0);
  }

  /// 涟漪每轮播放完成后的状态流转。
  void _onRippleStatus(AnimationStatus status) {
    if (status != AnimationStatus.completed || !mounted) {
      return;
    }
    switch (_phase) {
      case _HistoryTransitionPhase.forwardRevealing:
        _handleForwardRevealComplete();
        break;
      case _HistoryTransitionPhase.forwardWaiting:
        _handleForwardWaitingCycleComplete();
        break;
      case _HistoryTransitionPhase.reverseRevealing:
        _finishReverseReveal();
        break;
      default:
        break;
    }
  }

  void _onSettleStatus(AnimationStatus status) {
    if (status != AnimationStatus.completed || !mounted) {
      return;
    }
    switch (_phase) {
      case _HistoryTransitionPhase.forwardSettling:
        _completeForwardLocate();
        break;
      case _HistoryTransitionPhase.reverseSettling:
      case _HistoryTransitionPhase.directSettling:
        _finishExitToSearch();
        break;
      default:
        break;
    }
  }

  /// 正向揭示结束：数据已就绪则结算，否则移除旧快照并重复纯浪花波纹。
  void _handleForwardRevealComplete() {
    final windowId = context.popupWindowId;
    final locatorState = ref.read(historyLocatorProvider(windowId));
    if (locatorState.initialLoadCompleted) {
      _beginForwardSettle();
      return;
    }
    _disposeSnapshot();
    _phase = _HistoryTransitionPhase.forwardWaiting;
    _rippleController.duration = historyLocatorWaveRepeatDuration;
    if (mounted) {
      setState(() {});
    }
    _rippleController.forward(from: 0);
  }

  /// 纯浪花等待轮次结束：数据就绪后进入结算，否则继续完整播放下一轮。
  void _handleForwardWaitingCycleComplete() {
    final windowId = context.popupWindowId;
    final locatorState = ref.read(historyLocatorProvider(windowId));
    if (locatorState.initialLoadCompleted) {
      _beginForwardSettle();
      return;
    }
    scheduleMicrotask(() {
      if (!mounted || _phase != _HistoryTransitionPhase.forwardWaiting) {
        return;
      }
      _rippleController.forward(from: 0);
    });
  }

  /// 开始正向结算：先隐藏挂载真实定位列表，等待其对齐后滑入自然位置。
  void _beginForwardSettle() {
    final windowId = context.popupWindowId;
    final locatorState = ref.read(historyLocatorProvider(windowId));
    final targetId = locatorState.targetId;
    _disposeSnapshot();
    _rippleController.stop();
    if (targetId == null ||
        !locatorState.list.any((item) => item.id == targetId)) {
      _completeForwardLocate();
      return;
    }
    _phase = _HistoryTransitionPhase.forwardSettling;
    _returnIconVisible = true;
    _preparingSettle = true;
    _stageVisible = true;
    if (mounted) {
      setState(() {});
    }
  }

  /// 真实定位列表完成目标对齐后读取实际位置并进入位置结算。
  void _handleLocateAligned() {
    if (!mounted ||
        !_preparingSettle ||
        _phase != _HistoryTransitionPhase.forwardSettling) {
      return;
    }
    final windowId = context.popupWindowId;
    final targetId = ref.read(historyLocatorProvider(windowId)).targetId;
    if (targetId == null) {
      _completeForwardLocate();
      return;
    }
    _applyForwardSettle(targetId);
  }

  /// 读取对齐后的真实目标位置并切换到定位列表，必要时播放位置结算过渡。
  void _applyForwardSettle(int targetId) {
    final anchor = _locateAnchorRegistry.measure(
      targetId,
      boundaryKey: _contentBoundaryKey,
    );
    final realRect = anchor?.cardRect;
    final stageRect = _stageTargetRect;
    _preparingSettle = false;
    if (realRect == null || stageRect == null) {
      _completeForwardLocate();
      return;
    }
    final delta = stageRect.topLeft - realRect.topLeft;
    _stageVisible = false;
    _settleFromOffset = delta;
    if (mounted) {
      setState(() {});
    }
    if (delta == Offset.zero) {
      _completeForwardLocate();
      return;
    }
    _settleController.duration = historyLocatorSettleDuration;
    _settleController.forward(from: 0);
  }

  /// 完成正向定位结算：解除锁定、切换返回图标并触发目标高亮。
  void _completeForwardLocate() {
    final windowId = context.popupWindowId;
    _settleController.stop();
    _settleController.reset();
    _rippleController.stop();
    _disposeSnapshot();
    _stageVisible = false;
    _preparingSettle = false;
    _settleFromOffset = Offset.zero;
    _searchLayerOffset = Offset.zero;
    _phase = _HistoryTransitionPhase.locating;
    _returnIconVisible = true;
    _locked = false;
    _transitionBusy = false;
    final locatorState = ref.read(historyLocatorProvider(windowId));
    final targetId = locatorState.targetId;
    if (targetId != null &&
        locatorState.list.any((item) => item.id == targetId)) {
      _highlightedHistoryId = targetId;
      _highlightTimer?.cancel();
      _highlightTimer = Timer(locateHighlightDuration, () {
        if (!mounted) {
          return;
        }
        setState(() {
          _highlightedHistoryId = null;
        });
      });
    } else {
      _cancelHighlight();
    }
    if (mounted) {
      setState(() {});
    }
  }

  /// 仅由定位目标卡片返回图标触发反向镜像涟漪。
  Future<void> _startReverseRipple(History target) async {
    if (!mounted || _transitionBusy || _phase != _HistoryTransitionPhase.locating) {
      return;
    }
    final windowId = context.popupWindowId;
    final locatorState = ref.read(historyLocatorProvider(windowId));
    final targetId = locatorState.targetId;
    if (targetId == null) {
      return;
    }
    final boundaryBox = _contentBoundaryKey.currentContext?.findRenderObject()
        as RenderBox?;
    final locateAnchor = _locateAnchorRegistry.measure(
      targetId,
      boundaryKey: _contentBoundaryKey,
    );
    final searchAnchor = _searchAnchorRegistry.measure(
      targetId,
      boundaryKey: _contentBoundaryKey,
    );
    final boundarySize = boundaryBox?.size ?? Size.zero;
    final origin = locateAnchor?.origin ??
        Offset(boundarySize.width / 2, boundarySize.height / 2);
    final locateRect = locateAnchor?.cardRect;
    final searchRect = searchAnchor?.cardRect;
    final delta = locateRect != null && searchRect != null
        ? locateRect.topLeft - searchRect.topLeft
        : Offset.zero;
    final token = ++_transitionToken;
    _transitionBusy = true;
    _locked = true;
    setState(() {});
    final image = await _captureSnapshot();
    if (!mounted || token != _transitionToken) {
      image?.dispose();
      return;
    }
    if (image == null) {
      _transitionBusy = false;
      _locked = false;
      setState(() {});
      _returnToSearchDirect();
      return;
    }
    _origin = origin;
    _searchLayerOffset = delta;
    _settleFromOffset = delta;
    _snapshot = image;
    _snapshotInsideCircle = true;
    _returnIconVisible = false;
    _phase = _HistoryTransitionPhase.reverseRevealing;
    _rippleController.duration = historyLocatorReverseDuration;
    setState(() {});
    _rippleController.forward(from: 0);
  }

  /// 反向收缩结束：移除定位快照并结算搜索列表的临时对齐位移。
  void _finishReverseReveal() {
    _disposeSnapshot();
    _rippleController.stop();
    _phase = _HistoryTransitionPhase.reverseSettling;
    _settleFromOffset = _searchLayerOffset;
    if (_settleFromOffset == Offset.zero) {
      _finishExitToSearch();
      return;
    }
    _settleController.duration = historyLocatorSettleDuration;
    if (mounted) {
      setState(() {});
    }
    _settleController.forward(from: 0);
  }

  /// 左上角/AppBar 返回、系统返回、右键/详情菜单返回：不播涟漪直接切回搜索。
  void _returnToSearchDirect() {
    if (!mounted || _transitionBusy || _phase != _HistoryTransitionPhase.locating) {
      return;
    }
    final windowId = context.popupWindowId;
    final locatorState = ref.read(historyLocatorProvider(windowId));
    final targetId = locatorState.targetId;
    final locateAnchor = targetId == null
        ? null
        : _locateAnchorRegistry.measure(
            targetId,
            boundaryKey: _contentBoundaryKey,
          );
    final searchAnchor = targetId == null
        ? null
        : _searchAnchorRegistry.measure(
            targetId,
            boundaryKey: _contentBoundaryKey,
          );
    final locateRect = locateAnchor?.cardRect;
    final searchRect = searchAnchor?.cardRect;
    final delta = locateRect != null && searchRect != null
        ? locateRect.topLeft - searchRect.topLeft
        : Offset.zero;
    if (delta == Offset.zero) {
      _finishExitToSearch();
      return;
    }
    _transitionBusy = true;
    _locked = true;
    _returnIconVisible = false;
    _cancelHighlight();
    _searchLayerOffset = delta;
    _settleFromOffset = delta;
    _phase = _HistoryTransitionPhase.directSettling;
    setState(() {});
    _settleController.duration = historyLocatorSettleDuration;
    _settleController.forward(from: 0);
  }

  /// 退出定位态并恢复搜索层交互。
  void _finishExitToSearch() {
    if (!mounted) {
      return;
    }
    final windowId = context.popupWindowId;
    _transitionToken++;
    _disposeSnapshot();
    _rippleController.stop();
    _rippleController.reset();
    _settleController.stop();
    _settleController.reset();
    _locateSelectionController.clearAndExit();
    _searchLayerOffset = Offset.zero;
    _settleFromOffset = Offset.zero;
    _returnIconVisible = false;
    _stageVisible = false;
    _preparingSettle = false;
    _cancelHighlight();
    _phase = _HistoryTransitionPhase.idle;
    _locked = false;
    _transitionBusy = false;
    final locatorNotifier = ref.read(
      historyLocatorProvider(windowId).notifier,
    );
    locatorNotifier.reset();
    setState(() {});
  }

  /// 弹窗隐藏时立即清理未完成的定位过渡与定位状态。
  void _resetLocatorOnHide() {
    _transitionToken++;
    _disposeSnapshot();
    _rippleController.stop();
    _rippleController.reset();
    _settleController.stop();
    _settleController.reset();
    _locateSelectionController.clearAndExit();
    _searchLayerOffset = Offset.zero;
    _settleFromOffset = Offset.zero;
    _stageVisible = false;
    _preparingSettle = false;
    _returnIconVisible = false;
    _cancelHighlight();
    _phase = _HistoryTransitionPhase.idle;
    _locked = false;
    _transitionBusy = false;
    final windowId = context.popupWindowId;
    final locatorNotifier = ref.read(
      historyLocatorProvider(windowId).notifier,
    );
    locatorNotifier.reset();
  }

  /// 按当前筛选条件导出。
  void _exportAll() {
    final exportNotifier = ref.read(historyExportProvider.notifier);
    final windowId = context.popupWindowId;
    unawaited(
      exportNotifier.export(
        context,
        (lastId) {
          return ref.historyDao.getHistoriesPageByFilter(
            ref.read(searchProvider(windowId)).filter,
            true,
            lastId,
          );
        },
      ),
    );
  }

  /// 标题行与工具栏。
  Widget _buildHeader(
    BuildContext context,
    SearchState search,
    SearchNotifier searchNotifier,
  ) {
    final colors = context.appColors;
    final sp = context.cSpacings;
    // 整行空白处也属于输入框点击区域，避免点击行内空隙导致搜索框失焦。
    return Padding(
      padding: EdgeInsets.only(bottom: sp.sp3),
      child: Row(
        children: [
          Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                l10n.historyPageTitle,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: colors.ink,
                ),
              ),
              SizedBox(height: sp.sp1),
              Text(
                l10n.historyPageDesc,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 13, color: colors.muted),
              ),
            ],
          ),
          SizedBox(width: sp.sp6),
          Expanded(
            child: HistoryFilter(
              value: search.filter,
              devices: search.devices,
              tags: search.tags,
              sources: search.sources,
              onChanged: searchNotifier.updateFilter,
              onSearch: searchNotifier.search,
              onExport: _exportAll,
              selectionEnabled: _selectionController.enabled,
              onToggleSelection: _toggleSelection,
              grid: _grid,
              onToggleLayout: _toggleLayout,
            ),
          ),
        ],
      ),
    );
  }

  /// 多选数量条。
  Widget _buildSelectionCount(BuildContext context, int loaded) {
    final colors = context.appColors;
    return Text(
      l10n.historySelectedOf(_selectionController.selectedCount, loaded),
      style: TextStyle(fontSize: 13, color: colors.muted),
    );
  }

  /// 小屏列表顶部为快捷浮层预留的高度：浮层上下间距、面板高度，多选时再加数量条胶囊。
  double _quickBarReservedTop(BuildContext context, {required bool selecting}) {
    final sp = context.cSpacings;
    final base = sp.sp2 + _quickBarOverlayHeight + sp.sp2;
    return selecting ? base + sp.sp2 + _selectionCountPillHeight : base;
  }

  /// 多选数量条玻璃胶囊：宽度随文字收缩，卡片从下方穿过时被模糊，避免与数量文字叠在一起。
  Widget _buildSelectionCountPill(
    BuildContext context,
    int loaded,
  ) {
    final sp = context.cSpacings;
    final radii = context.cRadii;
    final shadows = context.cShadows;
    // 与快捷栏面板一致：玻璃自身不透点击，滚到胶囊下方的卡片不能从空白处被误触。
    return Listener(
      behavior: HitTestBehavior.opaque,
      child: SizedBox(
        height: _selectionCountPillHeight,
        child: CGlassSurface(
          small: true,
          borderRadius: radii.borderFull,
          boxShadow: shadows.pop,
          child: Center(
            widthFactor: 1,
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: sp.sp3),
              child: _buildSelectionCount(context, loaded),
            ),
          ),
        ),
      ),
    );
  }

  /// 小屏快捷浮层：玻璃面板与多选数量条固定叠在列表上方。
  Widget _buildQuickBarOverlay(
    BuildContext context,
    QuickBarConfig quickBar,
    SearchState search,
    SearchNotifier searchNotifier,
    int loaded,
  ) {
    final sp = context.cSpacings;
    final radii = context.cRadii;
    final shadows = context.cShadows;
    // 玻璃面板自身不透点击：滚动到面板下方的卡片不能从玻璃空白处被误触。
    final panel = Listener(
      behavior: HitTestBehavior.opaque,
      child: SizedBox(
        key: HistoryPage.quickBarPanelKey,
        height: _quickBarOverlayHeight,
        child: CGlassSurface(
          small: true,
          borderRadius: radii.borderFull,
          boxShadow: shadows.pop,
          // 撑满面板高度：玻璃着色层跟随子内容尺寸，不撑满会只剩下半截模糊层并让 chip 偏上。
          // 宽度随条目收缩，条目超宽时在面板内横向滚动。
          child: Center(
            widthFactor: 1,
            child: _buildQuickChips(context, quickBar, search, searchNotifier),
          ),
        ),
      ),
    );
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: EdgeInsets.fromLTRB(sp.sp4, sp.sp2, sp.sp4, 0),
          // 面板宽度随内容收缩，水平居中；超出可用宽度时在两侧留白内滚动。
          child: Align(alignment: Alignment.center, child: panel),
        ),
        if (_selectionController.enabled)
          Padding(
            padding: EdgeInsets.fromLTRB(sp.sp4, sp.sp2, sp.sp4, 0),
            child: Align(
              alignment: Alignment.centerLeft,
              child: _buildSelectionCountPill(context, loaded),
            ),
          ),
      ],
    );
  }

  /// 小屏类别快捷 chip 行：条目、顺序与颜色跟随快捷栏配置。
  Widget _buildQuickChips(
    BuildContext context,
    QuickBarConfig quickBar,
    SearchState search,
    SearchNotifier searchNotifier,
  ) {
    final sp = context.cSpacings;
    final radii = context.cRadii;
    final items = quickBar.normalizedItems();
    final filter = search.filter;
    final preference = ref.watch(preferenceSettingsProvider).value;
    return CChipRow(
      // 与面板的垂直留白一致（4）：内外胶囊端点同心，滚动内容由面板圆角裁切。
      padding: EdgeInsets.symmetric(horizontal: sp.sp1),
      chipPadding: EdgeInsets.symmetric(
        horizontal: sp.sp3,
        vertical: _quickBarChipVerticalPadding,
      ),
      // 未选中项与玻璃面板同底，仅选中项保留填充。
      chipBackgroundColor: Colors.transparent,
      chipBorderRadius: radii.borderFull,
      // 渐隐与外侧留白同宽，静止时首尾 chip 不被淡化。
      fadeExtent: sp.sp1,
      // 开启偏好后条目溢出时收敛浮层宽度到完整 chip 边界，避免露出半截 chip。
      wholeItemViewport: preference?.quickBarOverlayAutoWidth ?? false,
      items: quickBarChipItems(context, items),
      selectedKey: activeQuickBarKey(items, filter),
      onChanged: (key) {
        final item = quickBarItemByKey(items, key);
        if (item == null) {
          return;
        }
        final next = applyQuickBarItemFilter(filter, item);
        // 条件未变化时不重复查询。
        if (next.toString() == filter.toString()) {
          return;
        }
        searchNotifier.updateFilter(next);
      },
    );
  }
}
