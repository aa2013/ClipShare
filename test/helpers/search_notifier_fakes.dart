import 'package:clipshare/features/history/providers/search_provider.dart';
import 'package:clipshare/shared/models/history/search_filter.dart';
import 'package:nativeapi_flutter/nativeapi_flutter.dart' show WindowId;

/// 固定空搜索态：跳过真实 Notifier 对设备/标签/来源的异步依赖。
class FakeSearchNotifier extends SearchNotifier {
  @override
  SearchState build(WindowId? windowId) => SearchState(filter: SearchFilter());
}

/// 记录生效条件的搜索状态源：
/// 打开搜索页前可预置生效条件，提交后读取最近一次生效的草稿。
class RecordingSearchNotifier extends SearchNotifier {
  /// 最近一次提交生效的条件；未提交时为 null。
  SearchFilter? applied;

  @override
  SearchState build(WindowId? windowId) => SearchState(filter: SearchFilter());

  @override
  void updateFilter(SearchFilter filter) {
    applied = filter;
    state = state.copyWith(filter: filter);
  }

  /// 预置当前生效条件。
  void seed(SearchFilter filter) {
    state = state.copyWith(filter: filter);
  }
}
