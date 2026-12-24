import 'dart:async';

import 'package:clipshare/core/database/app_database.dart';
import 'package:clipshare/core/database/app_database_provider.dart';
import 'package:clipshare/core/database/extensions/history_extension.dart';
import 'package:clipshare/core/services/clipboard/clipboard_source_provider.dart';
import 'package:clipshare/core/services/device/device_provider.dart';
import 'package:clipshare/core/services/history/history_event.dart';
import 'package:clipshare/core/services/tag/tag_provider.dart';
import 'package:clipshare/features/history/providers/history_provider.dart';
import 'package:clipshare/features/history/providers/history_script_override_provider.dart';
import 'package:clipshare/features/history/utils/history_filter_match.dart';
import 'package:clipshare/shared/models/history/search_filter.dart';
import 'package:clipshare/shared/utils/log.dart';
import 'package:nativeapi_flutter/nativeapi_flutter.dart' show WindowId;
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:synchronized/synchronized.dart';

import '../../../core/database/app_tables.dart';

part 'search_provider.g.dart';

/// 历史搜索状态：搜索条件、筛选数据源与搜索结果。
class SearchState {
  /// 当前搜索条件。
  final SearchFilter filter;

  /// 可筛选设备（本机在前）。
  final List<Device> devices;

  /// 全部标签名。
  final List<String> tags;

  /// 全部来源（应用）信息。
  final List<AppInfo> sources;

  /// 是否处于搜索态；为 false 时页面展示实时历史流。
  final bool searching;

  /// 是否正在查询。
  final bool loading;

  /// 是否还有更多分页数据。
  final bool hasMore;

  /// 当前搜索结果列表。
  final List<History> list;

  const SearchState({
    required this.filter,
    this.devices = const [],
    this.tags = const [],
    this.sources = const [],
    this.searching = false,
    this.loading = false,
    this.hasMore = false,
    this.list = const [],
  });

  /// 搜索条件是否生效（与空条件比较）。
  bool get hasActiveFilter => filter.toString() != SearchFilter().toString();

  SearchState copyWith({
    SearchFilter? filter,
    List<Device>? devices,
    List<String>? tags,
    List<AppInfo>? sources,
    bool? searching,
    bool? loading,
    bool? hasMore,
    List<History>? list,
  }) {
    return SearchState(
      filter: filter ?? this.filter,
      devices: devices ?? this.devices,
      tags: tags ?? this.tags,
      sources: sources ?? this.sources,
      searching: searching ?? this.searching,
      loading: loading ?? this.loading,
      hasMore: hasMore ?? this.hasMore,
      list: list ?? this.list,
    );
  }
}

/// 历史搜索状态源：页面负责把它接入受控过滤器组件与列表。
///
/// 按原生窗口区分状态：[windowId] 为空表示主窗口，其余为弹窗窗口；
/// 弹窗与主窗口共享同一个 ProviderScope，不隔离会在窗口间串搜索条件与结果。
@Riverpod(keepAlive: true)
class SearchNotifier extends _$SearchNotifier {
  static const _tag = 'SearchNotifier';

  /// 搜索框实时搜索防抖。
  static const contentDebounce = Duration(milliseconds: 200);

  /// 加载动画最短展示时长，避免查询过快导致列表闪烁。
  static const minLoadingDuration = Duration(milliseconds: 300);

  HistoryScriptOverridesNotifier get _scriptOverrides => ref.read(historyScriptOverridesProvider.notifier);

  HistoriesNotifier get _histories => ref.read(historiesProvider.notifier);

  HistoryList get _realtimeHistories => ref.read(historiesProvider);

  Future<AppDatabase> get _db => ref.read(appDbProvider.future);

  Timer? _contentDebounce;

  /// 输入防抖期间待应用的关键词；显式筛选打断防抖时随新条件一并生效。
  String? _pendingContent;

  /// 实时历史变更事件订阅；搜索态据此增量维护结果列表。
  StreamSubscription<HistoryDeltaEvent>? _events;

  var _loadingMore = false;

  /// 分页游标：下一次加载更多从该 id 之前继续查询；删除列表尾部记录时不会回退。
  int? _cursor;
  final _lock = Lock();

  @override
  SearchState build(WindowId? windowId) {
    ref.onDispose(() {
      _contentDebounce?.cancel();
      _events?.cancel();
    });
    _events = _histories.events.listen(_onHistoryEvent);
    //首载筛选数据源（设备/标签/来源）
    unawaited(loadCondition());
    return SearchState(filter: SearchFilter());
  }

  /// 加载筛选数据源：设备（含本机）、标签、来源。
  Future<void> loadCondition() async {
    final deviceState = await ref.read(deviceProvider.future);
    final tagState = await ref.read(tagProvider.future);
    final sourceState = await ref.read(clipboardSourceProvider.future);

    final devices = deviceState.selfFirstList;
    state = state.copyWith(
      devices: devices,
      tags: tagState.list,
      sources: sourceState.appInfos,
    );
  }

  /// 更新搜索条件：取消待执行的输入防抖，条件生效时查询，清空时回退实时列表。
  void updateFilter(SearchFilter filter) {
    _contentDebounce?.cancel();
    // 防抖窗口内的显式筛选未改关键词时，保留待应用关键词一并生效，避免输入被静默丢弃；
    // 整体清空视为放弃输入，不合并
    final pending = _pendingContent;
    final isClearAll = filter.toString() == SearchFilter().toString();
    if (pending != null && !isClearAll && filter.content == state.filter.content) {
      filter = filter.copyWith(content: pending);
    }
    _pendingContent = null;
    final searching = filter.toString() != SearchFilter().toString();
    state = state.copyWith(filter: filter, searching: searching);
    if (searching) {
      unawaited(search());
    } else {
      _pruneClearedSearchOverrides();
      _cursor = null;
      state = state.copyWith(list: const [], hasMore: false);
    }
  }

  /// 搜索框关键词变化：默认防抖后应用条件并查询；[immediate] 为 true 时立即应用（提交或清空）。
  void setContent(String content, {bool immediate = false}) {
    _contentDebounce?.cancel();
    if (immediate) {
      _pendingContent = null;
      updateFilter(state.filter.copyWith(content: content));
      return;
    }
    _pendingContent = content;
    _contentDebounce = Timer(contentDebounce, () {
      updateFilter(state.filter.copyWith(content: content));
    });
  }

  /// 清空搜索条件，恢复实时列表。
  void reset() {
    _contentDebounce?.cancel();
    _pendingContent = null;
    _pruneClearedSearchOverrides();
    _cursor = null;
    state = state.copyWith(
      filter: SearchFilter(),
      searching: false,
      list: const [],
      hasMore: false,
    );
  }

  /// 将实时历史变更增量合并进搜索结果：匹配则插入或替换并重排，不再匹配或删除则移除。
  Future<void> _onHistoryEvent(HistoryDeltaEvent event) async {
    try {
      await _lock.synchronized(() async {
        if (!state.searching) {
          return;
        }
        final filter = state.filter;
        final history = event.history;
        final index = state.list.indexWhere((item) => item.id == history.id);
        if (event.isDelete) {
          if (index >= 0) {
            _removeSearchItemAt(index);
          }
          return;
        }
        final matches = await _matchesFilter(history, filter);
        // 等待标签查询期间条件可能已变化，交给新的查询重建结果。
        if (!state.searching || !identical(state.filter, filter)) {
          return;
        }
        if (!matches) {
          if (index >= 0) {
            _removeSearchItemAt(index);
          }
          return;
        }
        if (!_isInLoadedWindow(history, index >= 0)) {
          return;
        }
        final next = List<History>.of(state.list);
        if (index >= 0) {
          next[index] = history;
        } else {
          next.add(history);
        }
        next.sort(historyComparator);
        state = state.copyWith(list: next);
      });
    } catch (err, stack) {
      logger.error(_tag, err, stack);
    }
  }

  /// 判断历史记录是否匹配当前搜索条件；条件包含标签时查询该记录的标签。
  Future<bool> _matchesFilter(History history, SearchFilter filter) async {
    var tags = const <String>{};
    if (filter.tags.isNotEmpty) {
      final db = await _db;
      final tagList = await db.historyTagDao.list(history.id);
      tags = tagList.map((item) => item.tagName).toSet();
    }
    return historyMatchesFilter(history, filter, tags: tags);
  }

  /// 判断记录是否属于当前已加载的搜索窗口。
  ///
  /// 已加载的记录恒在窗口内；窗口外只有未完全加载时的置顶项或 id 不小于游标的记录
  /// 能进入首屏窗口，更早的未加载记录留给后续分页。
  bool _isInLoadedWindow(History history, bool loaded) {
    if (loaded) {
      return true;
    }
    if (!state.hasMore) {
      return true;
    }
    if (history.top) {
      return true;
    }
    final cursor = _cursor;
    return cursor != null && history.id >= cursor;
  }

  /// 从当前搜索结果移除指定下标的记录。
  void _removeSearchItemAt(int index) {
    final next = List<History>.of(state.list)..removeAt(index);
    state = state.copyWith(list: next);
  }

  /// 查询搜索首页。
  Future<void> search() => _query(silent: false);

  /// 执行查询并写入结果。
  ///
  /// [silent] 为 true 时（下拉刷新）不展示加载动画、不补足最短时长，
  /// 直接原地更新列表。
  Future<void> _query({required bool silent}) async {
    await _lock.synchronized(() async {
      final filter = state.filter;
      final beforeIds = state.list.map((item) => item.id).toSet();
      if (!silent) {
        state = state.copyWith(searching: true, loading: true);
      }
      if (!silent) {
        await Future.delayed(minLoadingDuration);
      }
      final db = await _db;
      final list = await db.historyDao.getHistoriesPageByFilter(filter, false);
      _cursor = list.isEmpty ? null : list.last.id;
      state = state.copyWith(
        list: list,
        loading: false,
        hasMore: list.length >= historyPageSize,
      );
      _pruneScriptOverrides(beforeIds);
    });
  }

  /// 搜索列表清空时清理已不在实时列表内存中的临时脚本结果。
  void _pruneClearedSearchOverrides() {
    final ids = state.list.map((item) => item.id).toSet();
    if (ids.isEmpty) {
      return;
    }
    final realtimeHistories = _realtimeHistories;
    final realtimeIds = realtimeHistories.map((item) => item.id).toSet();
    final removedIds = ids.where((id) => !realtimeIds.contains(id));
    if (removedIds.isEmpty) {
      return;
    }
    _scriptOverrides.removeOverrides(removedIds);
  }

  /// 搜索结果刷新后清理已离开当前搜索列表内存的临时脚本结果。
  void _pruneScriptOverrides(Set<int> beforeIds) {
    if (beforeIds.isEmpty) {
      return;
    }
    final currentIds = state.list.map((item) => item.id).toSet();
    final removedIds = beforeIds.where((id) => !currentIds.contains(id));
    if (removedIds.isEmpty) {
      return;
    }
    _scriptOverrides.removeOverrides(removedIds);
  }

  /// 分页加载更多。
  Future<void> loadMore() async {
    await _lock.synchronized(_loadMore);
  }

  Future<void> _loadMore() async {
    if (_loadingMore || !state.searching || !state.hasMore || state.list.isEmpty) {
      return;
    }
    _loadingMore = true;
    try {
      if (!state.searching || !state.hasMore || state.list.isEmpty) {
        return;
      }
      final filter = state.filter;
      final cursor = _cursor ?? state.list.last.id;
      final db = await _db;
      final page = await db.historyDao.getHistoriesPageByFilter(filter, false, cursor);
      if (page.isNotEmpty) {
        _cursor = page.last.id;
      }
      final merged = <int, History>{
        for (final item in state.list) item.id: item,
        for (final item in page) item.id: item,
      }.values.toList()
        ..sort(historyComparator);
      state = state.copyWith(
        list: merged,
        hasMore: page.length >= historyPageSize,
      );
    } finally {
      _loadingMore = false;
    }
  }

  /// 下拉刷新当前筛选条件的第一页。
  Future<void> refresh() => _query(silent: true);

  /// 回到顶部时裁剪当前结果并重置分页游标。
  Future<void> trimToFirstPage() async {
    await _lock.synchronized(() {
      final beforeIds = state.list.map((item) => item.id).toSet();
      final list = state.list.take(historyPageSize).toList();
      _cursor = list.isEmpty ? null : list.last.id;
      state = state.copyWith(
        list: list,
        hasMore: state.list.length >= historyPageSize,
      );
      _pruneScriptOverrides(beforeIds);
    });
  }
}
