// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'forward_settings_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// 读取中转相关配置。

@ProviderFor(forwardSettings)
final forwardSettingsProvider = ForwardSettingsProvider._();

/// 读取中转相关配置。

final class ForwardSettingsProvider
    extends
        $FunctionalProvider<
          AsyncValue<ForwardSettings>,
          ForwardSettings,
          FutureOr<ForwardSettings>
        >
    with $FutureModifier<ForwardSettings>, $FutureProvider<ForwardSettings> {
  /// 读取中转相关配置。
  ForwardSettingsProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'forwardSettingsProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$forwardSettingsHash();

  @$internal
  @override
  $FutureProviderElement<ForwardSettings> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<ForwardSettings> create(Ref ref) {
    return forwardSettings(ref);
  }
}

String _$forwardSettingsHash() => r'034588635f119a23054bb8158bed508bdaeeb01a';
