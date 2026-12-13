import 'package:clipshare/features/history/providers/search_provider.dart';
import 'package:clipshare/shared/models/history/search_filter.dart';
import 'package:nativeapi_flutter/nativeapi_flutter.dart' show WindowId;
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'history_search_ui_provider.g.dart';

/// 小屏历史搜索页的编辑态。
///
/// 搜索行关键词与五维条件共用这份草稿：状态源随搜索页创建，创建时从
/// 当前生效条件回填；只有提交才写回搜索状态，页面销毁即丢弃草稿。
class HistorySearchUiState {
  /// 五维条件草稿；关键词单独存放在 [keyword]，不参与该条件。
  final SearchFilter filter;

  /// 搜索行关键词草稿。
  final String keyword;

  const HistorySearchUiState({
    required this.filter,
    required this.keyword,
  });
}

/// 小屏历史搜索页状态源：顶栏搜索行与筛选表单共享同一份草稿。
///
/// 仅由搜索页使用，页面退出后随 autoDispose 一起销毁；按原生窗口区分，
/// 与 [searchProvider] 使用同一个窗口 id。
@riverpod
class HistorySearchUi extends _$HistorySearchUi {
  SearchNotifier get _search => ref.read(searchProvider(windowId).notifier);

  SearchState get _searchState => ref.read(searchProvider(windowId));

  @override
  HistorySearchUiState build(WindowId? windowId) {
    final applied = _searchState.filter;
    return HistorySearchUiState(
      filter: applied.copyWith(content: ''),
      keyword: applied.content,
    );
  }

  /// 更新五维条件草稿。
  void setFilter(SearchFilter filter) {
    state = HistorySearchUiState(
      filter: filter,
      keyword: state.keyword,
    );
  }

  /// 更新关键词草稿。
  void setKeyword(String keyword) {
    if (state.keyword == keyword) {
      return;
    }
    state = HistorySearchUiState(
      filter: state.filter,
      keyword: keyword,
    );
  }

  /// 重置草稿：清空关键词与五维条件，保留内容类型（类别快捷栏不在搜索页内编辑）。
  void reset() {
    state = HistorySearchUiState(
      filter: SearchFilter(type: state.filter.type),
      keyword: '',
    );
  }

  /// 提交草稿：关键词与五维条件一并生效；页面在提交后自行返回列表。
  void submit() {
    final draft = state.filter.copyWith(content: state.keyword);
    _search.updateFilter(draft);
  }
}
