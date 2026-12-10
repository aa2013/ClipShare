import 'package:clipshare/features/history/providers/search_provider.dart';
import 'package:clipshare/shared/models/search_filter.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'history_search_ui_provider.g.dart';

/// 小屏历史搜索页的编辑态。
///
/// 搜索行关键词与五维条件共用这份草稿：打开时从当前生效条件回填，
/// 只有提交才写回搜索状态；返回或切节直接丢弃草稿。
class HistorySearchUiState {
  /// 是否处于搜索页。
  final bool open;

  /// 五维条件草稿；关键词单独存放在 [keyword]，不参与该条件。
  final SearchFilter filter;

  /// 搜索行关键词草稿。
  final String keyword;

  HistorySearchUiState({
    required this.open,
    required this.filter,
    required this.keyword,
  });

  /// 关闭态：没有仍生效的草稿。
  factory HistorySearchUiState.closed() {
    return HistorySearchUiState(
      open: false,
      filter: SearchFilter(),
      keyword: '',
    );
  }
}

/// 小屏历史搜索页状态源：顶栏搜索行与筛选表单共享同一份草稿。
@riverpod
class HistorySearchUi extends _$HistorySearchUi {
  SearchNotifier get _search => ref.read(searchProvider.notifier);

  SearchState get _searchState => ref.read(searchProvider);

  @override
  HistorySearchUiState build() => HistorySearchUiState.closed();

  /// 打开搜索页：把当前生效条件回填为草稿。
  void open() {
    final applied = _searchState.filter;
    state = HistorySearchUiState(
      open: true,
      filter: applied.copyWith(content: ''),
      keyword: applied.content,
    );
  }

  /// 关闭搜索页并丢弃草稿，已生效的条件保持不变。
  void close() {
    state = HistorySearchUiState.closed();
  }

  /// 更新五维条件草稿。
  void setFilter(SearchFilter filter) {
    if (!state.open) {
      return;
    }
    state = HistorySearchUiState(
      open: true,
      filter: filter,
      keyword: state.keyword,
    );
  }

  /// 更新关键词草稿。
  void setKeyword(String keyword) {
    if (!state.open || state.keyword == keyword) {
      return;
    }
    state = HistorySearchUiState(
      open: true,
      filter: state.filter,
      keyword: keyword,
    );
  }

  /// 重置草稿：清空关键词与五维条件，保留内容类型（类别快捷栏不在搜索页内编辑）。
  void reset() {
    if (!state.open) {
      return;
    }
    state = HistorySearchUiState(
      open: true,
      filter: SearchFilter(type: state.filter.type),
      keyword: '',
    );
  }

  /// 提交草稿：关键词与五维条件一并生效，随后关闭搜索页。
  void submit() {
    if (!state.open) {
      return;
    }
    final draft = state.filter.copyWith(content: state.keyword);
    _search.updateFilter(draft);
    state = HistorySearchUiState.closed();
  }
}
