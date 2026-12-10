// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'sync_receive_dispatcher_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// 同步消息接收分发层
///
/// 负责把载荷解析为强类型事件并投递到事件流

@ProviderFor(SyncReceiveDispatcher)
final syncReceiveDispatcherProvider = SyncReceiveDispatcherProvider._();

/// 同步消息接收分发层
///
/// 负责把载荷解析为强类型事件并投递到事件流
final class SyncReceiveDispatcherProvider
    extends $NotifierProvider<SyncReceiveDispatcher, void> {
  /// 同步消息接收分发层
  ///
  /// 负责把载荷解析为强类型事件并投递到事件流
  SyncReceiveDispatcherProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'syncReceiveDispatcherProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$syncReceiveDispatcherHash();

  @$internal
  @override
  SyncReceiveDispatcher create() => SyncReceiveDispatcher();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(void value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<void>(value),
    );
  }
}

String _$syncReceiveDispatcherHash() =>
    r'a239ad138bac93f4bd83b41e21a83b5f96481a88';

/// 同步消息接收分发层
///
/// 负责把载荷解析为强类型事件并投递到事件流

abstract class _$SyncReceiveDispatcher extends $Notifier<void> {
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
