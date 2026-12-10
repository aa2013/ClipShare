// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'main_window_visibility_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// 主窗口可见状态：窗口已显示且未最小化。
///
/// 桌面端由窗口事件维护；移动端没有主窗口概念，恒为可见。

@ProviderFor(MainWindowVisibility)
final mainWindowVisibilityProvider = MainWindowVisibilityProvider._();

/// 主窗口可见状态：窗口已显示且未最小化。
///
/// 桌面端由窗口事件维护；移动端没有主窗口概念，恒为可见。
final class MainWindowVisibilityProvider
    extends $NotifierProvider<MainWindowVisibility, bool> {
  /// 主窗口可见状态：窗口已显示且未最小化。
  ///
  /// 桌面端由窗口事件维护；移动端没有主窗口概念，恒为可见。
  MainWindowVisibilityProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'mainWindowVisibilityProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$mainWindowVisibilityHash();

  @$internal
  @override
  MainWindowVisibility create() => MainWindowVisibility();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(bool value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<bool>(value),
    );
  }
}

String _$mainWindowVisibilityHash() =>
    r'8f77b76f09e11c1be851253959fd5b17940a1b53';

/// 主窗口可见状态：窗口已显示且未最小化。
///
/// 桌面端由窗口事件维护；移动端没有主窗口概念，恒为可见。

abstract class _$MainWindowVisibility extends $Notifier<bool> {
  bool build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<bool, bool>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<bool, bool>,
              bool,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
