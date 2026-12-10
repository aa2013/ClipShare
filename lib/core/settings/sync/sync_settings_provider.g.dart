// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'sync_settings_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(syncSettings)
final syncSettingsProvider = SyncSettingsProvider._();

final class SyncSettingsProvider
    extends
        $FunctionalProvider<
          AsyncValue<SyncSettings>,
          SyncSettings,
          FutureOr<SyncSettings>
        >
    with $FutureModifier<SyncSettings>, $FutureProvider<SyncSettings> {
  SyncSettingsProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'syncSettingsProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$syncSettingsHash();

  @$internal
  @override
  $FutureProviderElement<SyncSettings> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<SyncSettings> create(Ref ref) {
    return syncSettings(ref);
  }
}

String _$syncSettingsHash() => r'd8104fc18cb6a51bfc28845eacb414f8a0a7bf7a';
