// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'log_settings_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(logSettings)
final logSettingsProvider = LogSettingsProvider._();

final class LogSettingsProvider
    extends
        $FunctionalProvider<
          AsyncValue<LogSettings>,
          LogSettings,
          FutureOr<LogSettings>
        >
    with $FutureModifier<LogSettings>, $FutureProvider<LogSettings> {
  LogSettingsProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'logSettingsProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$logSettingsHash();

  @$internal
  @override
  $FutureProviderElement<LogSettings> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<LogSettings> create(Ref ref) {
    return logSettings(ref);
  }
}

String _$logSettingsHash() => r'2d64302f991f1954fd85007b01d851f6c6d05518';
