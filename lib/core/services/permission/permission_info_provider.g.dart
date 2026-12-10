// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'permission_info_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(PermissionInfoNotifier)
final permissionInfoProvider = PermissionInfoNotifierProvider._();

final class PermissionInfoNotifierProvider
    extends $AsyncNotifierProvider<PermissionInfoNotifier, PermissionInfo> {
  PermissionInfoNotifierProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'permissionInfoProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$permissionInfoNotifierHash();

  @$internal
  @override
  PermissionInfoNotifier create() => PermissionInfoNotifier();
}

String _$permissionInfoNotifierHash() =>
    r'2a94cfc89015bd76184707810f37a9241b349369';

abstract class _$PermissionInfoNotifier extends $AsyncNotifier<PermissionInfo> {
  FutureOr<PermissionInfo> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<AsyncValue<PermissionInfo>, PermissionInfo>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AsyncValue<PermissionInfo>, PermissionInfo>,
              AsyncValue<PermissionInfo>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
