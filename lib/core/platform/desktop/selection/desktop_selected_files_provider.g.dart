// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'desktop_selected_files_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// 读取桌面/资源管理器当前选中项并派发外部文件事件。

@ProviderFor(DesktopSelectedFilesNotifier)
final desktopSelectedFilesProvider = DesktopSelectedFilesNotifierProvider._();

/// 读取桌面/资源管理器当前选中项并派发外部文件事件。
final class DesktopSelectedFilesNotifierProvider
    extends $NotifierProvider<DesktopSelectedFilesNotifier, void> {
  /// 读取桌面/资源管理器当前选中项并派发外部文件事件。
  DesktopSelectedFilesNotifierProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'desktopSelectedFilesProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$desktopSelectedFilesNotifierHash();

  @$internal
  @override
  DesktopSelectedFilesNotifier create() => DesktopSelectedFilesNotifier();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(void value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<void>(value),
    );
  }
}

String _$desktopSelectedFilesNotifierHash() =>
    r'b228abf59b9438b6d638d1c4e58a3559576f482e';

/// 读取桌面/资源管理器当前选中项并派发外部文件事件。

abstract class _$DesktopSelectedFilesNotifier extends $Notifier<void> {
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
