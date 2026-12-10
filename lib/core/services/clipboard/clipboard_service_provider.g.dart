// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'clipboard_service_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// 剪贴板核心服务

@ProviderFor(ClipboardNotifier)
final clipboardProvider = ClipboardNotifierProvider._();

/// 剪贴板核心服务
final class ClipboardNotifierProvider
    extends $AsyncNotifierProvider<ClipboardNotifier, void> {
  /// 剪贴板核心服务
  ClipboardNotifierProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'clipboardProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$clipboardNotifierHash();

  @$internal
  @override
  ClipboardNotifier create() => ClipboardNotifier();
}

String _$clipboardNotifierHash() => r'cee2e4b5b1cd177e5954d80147ec63e62451c3a2';

/// 剪贴板核心服务

abstract class _$ClipboardNotifier extends $AsyncNotifier<void> {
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
