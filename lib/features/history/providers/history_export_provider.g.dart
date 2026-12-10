// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'history_export_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// 历史记录导出

@ProviderFor(HistoryExportNotifier)
final historyExportProvider = HistoryExportNotifierProvider._();

/// 历史记录导出
final class HistoryExportNotifierProvider
    extends $NotifierProvider<HistoryExportNotifier, void> {
  /// 历史记录导出
  HistoryExportNotifierProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'historyExportProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$historyExportNotifierHash();

  @$internal
  @override
  HistoryExportNotifier create() => HistoryExportNotifier();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(void value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<void>(value),
    );
  }
}

String _$historyExportNotifierHash() =>
    r'7375680af652ddce8ccd718cfbb8497ba175a1dd';

/// 历史记录导出

abstract class _$HistoryExportNotifier extends $Notifier<void> {
  void build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<void, void>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<void, void>,
              void,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
