// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'script_sync_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// 自定义脚本同步处理器。

@ProviderFor(ScriptSyncNotifier)
final scriptSyncProvider = ScriptSyncNotifierProvider._();

/// 自定义脚本同步处理器。
final class ScriptSyncNotifierProvider
    extends $NotifierProvider<ScriptSyncNotifier, void> {
  /// 自定义脚本同步处理器。
  ScriptSyncNotifierProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'scriptSyncProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$scriptSyncNotifierHash();

  @$internal
  @override
  ScriptSyncNotifier create() => ScriptSyncNotifier();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(void value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<void>(value),
    );
  }
}

String _$scriptSyncNotifierHash() =>
    r'96e20edb5bd3e45eab47eb138d96a80f72c68939';

/// 自定义脚本同步处理器。

abstract class _$ScriptSyncNotifier extends $Notifier<void> {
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
