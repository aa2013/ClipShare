// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'sync_auto_copy_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
///同步接收自动复制服务

@ProviderFor(SyncAutoCopy)
final syncAutoCopyProvider = SyncAutoCopyProvider._();

///同步接收自动复制服务
final class SyncAutoCopyProvider extends $NotifierProvider<SyncAutoCopy, void> {
  ///同步接收自动复制服务
  SyncAutoCopyProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'syncAutoCopyProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$syncAutoCopyHash();

  @$internal
  @override
  SyncAutoCopy create() => SyncAutoCopy();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(void value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<void>(value),
    );
  }
}

String _$syncAutoCopyHash() => r'2d7f07d9cf79357a1bca59ab86eba056fed7fcb5';

///同步接收自动复制服务

abstract class _$SyncAutoCopy extends $Notifier<void> {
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
