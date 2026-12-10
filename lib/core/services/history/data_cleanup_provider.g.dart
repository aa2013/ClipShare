// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'data_cleanup_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// 数据清理服务

@ProviderFor(DataCleanupNotifier)
final dataCleanupProvider = DataCleanupNotifierProvider._();

/// 数据清理服务
final class DataCleanupNotifierProvider
    extends $AsyncNotifierProvider<DataCleanupNotifier, void> {
  /// 数据清理服务
  DataCleanupNotifierProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'dataCleanupProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$dataCleanupNotifierHash();

  @$internal
  @override
  DataCleanupNotifier create() => DataCleanupNotifier();
}

String _$dataCleanupNotifierHash() =>
    r'b80d567103398549425111df38789fa71c7733f4';

/// 数据清理服务

abstract class _$DataCleanupNotifier extends $AsyncNotifier<void> {
  FutureOr<void> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<AsyncValue<void>, void>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AsyncValue<void>, void>,
              AsyncValue<void>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
