// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'app_update_settings_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// 读取应用更新相关配置。

@ProviderFor(appUpdateSettings)
final appUpdateSettingsProvider = AppUpdateSettingsProvider._();

/// 读取应用更新相关配置。

final class AppUpdateSettingsProvider
    extends
        $FunctionalProvider<
          AsyncValue<AppUpdateSettings>,
          AppUpdateSettings,
          FutureOr<AppUpdateSettings>
        >
    with
        $FutureModifier<AppUpdateSettings>,
        $FutureProvider<AppUpdateSettings> {
  /// 读取应用更新相关配置。
  AppUpdateSettingsProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'appUpdateSettingsProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$appUpdateSettingsHash();

  @$internal
  @override
  $FutureProviderElement<AppUpdateSettings> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<AppUpdateSettings> create(Ref ref) {
    return appUpdateSettings(ref);
  }
}

String _$appUpdateSettingsHash() => r'bbfcf2734126f7f1c0f99f515f45b90cf05398af';
