// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'history_search_ui_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// 小屏历史搜索页状态源：顶栏搜索行与筛选表单共享同一份草稿。

@ProviderFor(HistorySearchUi)
final historySearchUiProvider = HistorySearchUiProvider._();

/// 小屏历史搜索页状态源：顶栏搜索行与筛选表单共享同一份草稿。
final class HistorySearchUiProvider
    extends $NotifierProvider<HistorySearchUi, HistorySearchUiState> {
  /// 小屏历史搜索页状态源：顶栏搜索行与筛选表单共享同一份草稿。
  HistorySearchUiProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'historySearchUiProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$historySearchUiHash();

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
}

String _$historySearchUiHash() => r'f870a59cb963e4cf125b9e35aa6c54d6503e950c';

/// 小屏历史搜索页状态源：顶栏搜索行与筛选表单共享同一份草稿。

abstract class _$HistorySearchUi extends $Notifier<HistorySearchUiState> {
  HistorySearchUiState build();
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
    return element.handleCreate(ref, build);
  }
}
