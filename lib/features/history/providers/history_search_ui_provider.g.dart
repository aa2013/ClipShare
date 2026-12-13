// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'history_search_ui_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// 小屏历史搜索页状态源：顶栏搜索行与筛选表单共享同一份草稿。
///
/// 仅由搜索页使用，页面退出后随 autoDispose 一起销毁；按原生窗口区分，
/// 与 [searchProvider] 使用同一个窗口 id。

@ProviderFor(HistorySearchUi)
final historySearchUiProvider = HistorySearchUiFamily._();

/// 小屏历史搜索页状态源：顶栏搜索行与筛选表单共享同一份草稿。
///
/// 仅由搜索页使用，页面退出后随 autoDispose 一起销毁；按原生窗口区分，
/// 与 [searchProvider] 使用同一个窗口 id。
final class HistorySearchUiProvider
    extends $NotifierProvider<HistorySearchUi, HistorySearchUiState> {
  /// 小屏历史搜索页状态源：顶栏搜索行与筛选表单共享同一份草稿。
  ///
  /// 仅由搜索页使用，页面退出后随 autoDispose 一起销毁；按原生窗口区分，
  /// 与 [searchProvider] 使用同一个窗口 id。
  HistorySearchUiProvider._({
    required HistorySearchUiFamily super.from,
    required WindowId? super.argument,
  }) : super(
         retry: null,
         name: r'historySearchUiProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$historySearchUiHash();

  @override
  String toString() {
    return r'historySearchUiProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  HistorySearchUi create() => HistorySearchUi();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(HistorySearchUiState value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<HistorySearchUiState>(value),
    );
  }

  @override
  bool operator ==(Object other) {
    return other is HistorySearchUiProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$historySearchUiHash() => r'6ece877a006f7df1724b248ebeef31c710d7022f';

/// 小屏历史搜索页状态源：顶栏搜索行与筛选表单共享同一份草稿。
///
/// 仅由搜索页使用，页面退出后随 autoDispose 一起销毁；按原生窗口区分，
/// 与 [searchProvider] 使用同一个窗口 id。

final class HistorySearchUiFamily extends $Family
    with
        $ClassFamilyOverride<
          HistorySearchUi,
          HistorySearchUiState,
          HistorySearchUiState,
          HistorySearchUiState,
          WindowId?
        > {
  HistorySearchUiFamily._()
    : super(
        retry: null,
        name: r'historySearchUiProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// 小屏历史搜索页状态源：顶栏搜索行与筛选表单共享同一份草稿。
  ///
  /// 仅由搜索页使用，页面退出后随 autoDispose 一起销毁；按原生窗口区分，
  /// 与 [searchProvider] 使用同一个窗口 id。

  HistorySearchUiProvider call(WindowId? windowId) =>
      HistorySearchUiProvider._(argument: windowId, from: this);

  @override
  String toString() => r'historySearchUiProvider';
}

/// 小屏历史搜索页状态源：顶栏搜索行与筛选表单共享同一份草稿。
///
/// 仅由搜索页使用，页面退出后随 autoDispose 一起销毁；按原生窗口区分，
/// 与 [searchProvider] 使用同一个窗口 id。

abstract class _$HistorySearchUi extends $Notifier<HistorySearchUiState> {
  late final _$args = ref.$arg as WindowId?;
  WindowId? get windowId => _$args;

  HistorySearchUiState build(WindowId? windowId);
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<HistorySearchUiState, HistorySearchUiState>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<HistorySearchUiState, HistorySearchUiState>,
              HistorySearchUiState,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, () => build(_$args));
  }
}
