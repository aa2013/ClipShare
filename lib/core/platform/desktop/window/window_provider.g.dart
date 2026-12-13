// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'window_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// 主窗口生命周期服务。
///
/// 负责接管系统关闭行为、显示主窗口以及安全退出应用。

@ProviderFor(WindowNotifier)
final windowProvider = WindowNotifierProvider._();

/// 主窗口生命周期服务。
///
/// 负责接管系统关闭行为、显示主窗口以及安全退出应用。
final class WindowNotifierProvider
    extends $NotifierProvider<WindowNotifier, void> {
  /// 主窗口生命周期服务。
  ///
  /// 负责接管系统关闭行为、显示主窗口以及安全退出应用。
  WindowNotifierProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'windowProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$windowNotifierHash();

  @$internal
  @override
  WindowNotifier create() => WindowNotifier();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(void value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<void>(value),
    );
  }
}

String _$windowNotifierHash() => r'db3081d7a3997f892954c3b581bf7a84a6faba4a';

/// 主窗口生命周期服务。
///
/// 负责接管系统关闭行为、显示主窗口以及安全退出应用。

abstract class _$WindowNotifier extends $Notifier<void> {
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
