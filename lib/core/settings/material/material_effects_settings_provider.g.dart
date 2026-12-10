// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'material_effects_settings_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// 读取全局材质效果偏好；未写入配置时默认两项均开启。

@ProviderFor(materialEffectsSettings)
final materialEffectsSettingsProvider = MaterialEffectsSettingsProvider._();

/// 读取全局材质效果偏好；未写入配置时默认两项均开启。

final class MaterialEffectsSettingsProvider
    extends
        $FunctionalProvider<
          AsyncValue<MaterialEffectsSettings>,
          MaterialEffectsSettings,
          FutureOr<MaterialEffectsSettings>
        >
    with
        $FutureModifier<MaterialEffectsSettings>,
        $FutureProvider<MaterialEffectsSettings> {
  /// 读取全局材质效果偏好；未写入配置时默认两项均开启。
  MaterialEffectsSettingsProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'materialEffectsSettingsProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$materialEffectsSettingsHash();

  @$internal
  @override
  $FutureProviderElement<MaterialEffectsSettings> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<MaterialEffectsSettings> create(Ref ref) {
    return materialEffectsSettings(ref);
  }
}

String _$materialEffectsSettingsHash() =>
    r'1ce7f830d83a18bc0aa2b07c910faceed7152582';
