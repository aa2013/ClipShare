// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'tray_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// 桌面端系统托盘服务。

@ProviderFor(TrayNotifier)
final trayProvider = TrayNotifierProvider._();

/// 桌面端系统托盘服务。
final class TrayNotifierProvider
    extends $AsyncNotifierProvider<TrayNotifier, void> {
  /// 桌面端系统托盘服务。
  TrayNotifierProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'trayProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$trayNotifierHash();

  @$internal
  @override
  TrayNotifier create() => TrayNotifier();
}

String _$trayNotifierHash() => r'0b41799f11f4708f1c0dc3e31174550c5e849682';

/// 桌面端系统托盘服务。

abstract class _$TrayNotifier extends $AsyncNotifier<void> {
  FutureOr<void> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<AsyncValue<void>, void>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AsyncValue<void>, void>,
              AsyncValue<void>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
