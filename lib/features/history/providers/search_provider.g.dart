// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'search_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// 历史搜索状态源：页面负责把它接入受控过滤器组件与列表。
///
/// 按原生窗口区分状态：[windowId] 为空表示主窗口，其余为弹窗窗口；
/// 弹窗与主窗口共享同一个 ProviderScope，不隔离会在窗口间串搜索条件与结果。

@ProviderFor(SearchNotifier)
final searchProvider = SearchNotifierFamily._();

/// 历史搜索状态源：页面负责把它接入受控过滤器组件与列表。
///
/// 按原生窗口区分状态：[windowId] 为空表示主窗口，其余为弹窗窗口；
/// 弹窗与主窗口共享同一个 ProviderScope，不隔离会在窗口间串搜索条件与结果。
final class SearchNotifierProvider
    extends $NotifierProvider<SearchNotifier, SearchState> {
  /// 历史搜索状态源：页面负责把它接入受控过滤器组件与列表。
  ///
  /// 按原生窗口区分状态：[windowId] 为空表示主窗口，其余为弹窗窗口；
  /// 弹窗与主窗口共享同一个 ProviderScope，不隔离会在窗口间串搜索条件与结果。
  SearchNotifierProvider._({
    required SearchNotifierFamily super.from,
    required WindowId? super.argument,
  }) : super(
         retry: null,
         name: r'searchProvider',
         isAutoDispose: false,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$searchNotifierHash();

  @override
  String toString() {
    return r'searchProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  SearchNotifier create() => SearchNotifier();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(SearchState value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<SearchState>(value),
    );
  }

  @override
  bool operator ==(Object other) {
    return other is SearchNotifierProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$searchNotifierHash() => r'3b52dd0f7255d7ba724cf5d7670e2998f179c748';

/// 历史搜索状态源：页面负责把它接入受控过滤器组件与列表。
///
/// 按原生窗口区分状态：[windowId] 为空表示主窗口，其余为弹窗窗口；
/// 弹窗与主窗口共享同一个 ProviderScope，不隔离会在窗口间串搜索条件与结果。

final class SearchNotifierFamily extends $Family
    with
        $ClassFamilyOverride<
          SearchNotifier,
          SearchState,
          SearchState,
          SearchState,
          WindowId?
        > {
  SearchNotifierFamily._()
    : super(
        retry: null,
        name: r'searchProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: false,
      );

  /// 历史搜索状态源：页面负责把它接入受控过滤器组件与列表。
  ///
  /// 按原生窗口区分状态：[windowId] 为空表示主窗口，其余为弹窗窗口；
  /// 弹窗与主窗口共享同一个 ProviderScope，不隔离会在窗口间串搜索条件与结果。

  SearchNotifierProvider call(WindowId? windowId) =>
      SearchNotifierProvider._(argument: windowId, from: this);

  @override
  String toString() => r'searchProvider';
}

/// 历史搜索状态源：页面负责把它接入受控过滤器组件与列表。
///
/// 按原生窗口区分状态：[windowId] 为空表示主窗口，其余为弹窗窗口；
/// 弹窗与主窗口共享同一个 ProviderScope，不隔离会在窗口间串搜索条件与结果。

abstract class _$SearchNotifier extends $Notifier<SearchState> {
  late final _$args = ref.$arg as WindowId?;
  WindowId? get windowId => _$args;

  SearchState build(WindowId? windowId);
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<SearchState, SearchState>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<SearchState, SearchState>,
              SearchState,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, () => build(_$args));
  }
}
