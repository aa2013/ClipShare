// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'quick_bar_config_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// 侧栏快捷栏配置；未写入过或解析失败时回退默认配置。

@ProviderFor(quickBarConfig)
final quickBarConfigProvider = QuickBarConfigProvider._();

/// 侧栏快捷栏配置；未写入过或解析失败时回退默认配置。

final class QuickBarConfigProvider
    extends
        $FunctionalProvider<
          AsyncValue<QuickBarConfig>,
          QuickBarConfig,
          FutureOr<QuickBarConfig>
        >
    with $FutureModifier<QuickBarConfig>, $FutureProvider<QuickBarConfig> {
  /// 侧栏快捷栏配置；未写入过或解析失败时回退默认配置。
  QuickBarConfigProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'quickBarConfigProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$quickBarConfigHash();

  @$internal
  @override
  $FutureProviderElement<QuickBarConfig> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<QuickBarConfig> create(Ref ref) {
    return quickBarConfig(ref);
  }
}

String _$quickBarConfigHash() => r'927120fe33c36b4173df59d1e686db79b79964e3';
