// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'history_recorder_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(HistoryRecorderNotifier)
final historyRecorderProvider = HistoryRecorderNotifierProvider._();

final class HistoryRecorderNotifierProvider
    extends $AsyncNotifierProvider<HistoryRecorderNotifier, void> {
  HistoryRecorderNotifierProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'historyRecorderProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$historyRecorderNotifierHash();

  @$internal
  @override
  HistoryRecorderNotifier create() => HistoryRecorderNotifier();
}

String _$historyRecorderNotifierHash() =>
    r'e4700dfcde75896135fa2b1070241a1efd25e929';

abstract class _$HistoryRecorderNotifier extends $AsyncNotifier<void> {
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
