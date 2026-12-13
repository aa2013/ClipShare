// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'window_control_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// 桌面端窗体控制（最大化/最小化/关闭等）运行时能力。
///
/// 按原生窗口区分状态：[windowId] 为空表示主窗口，其余为弹窗窗口。

@ProviderFor(WindowControlNotifier)
final windowControlProvider = WindowControlNotifierFamily._();

/// 桌面端窗体控制（最大化/最小化/关闭等）运行时能力。
///
/// 按原生窗口区分状态：[windowId] 为空表示主窗口，其余为弹窗窗口。
final class WindowControlNotifierProvider
    extends $NotifierProvider<WindowControlNotifier, WindowControlState> {
  /// 桌面端窗体控制（最大化/最小化/关闭等）运行时能力。
  ///
  /// 按原生窗口区分状态：[windowId] 为空表示主窗口，其余为弹窗窗口。
  WindowControlNotifierProvider._({
    required WindowControlNotifierFamily super.from,
    required WindowId? super.argument,
  }) : super(
         retry: null,
         name: r'windowControlProvider',
         isAutoDispose: false,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$windowControlNotifierHash();

  @override
  String toString() {
    return r'windowControlProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  WindowControlNotifier create() => WindowControlNotifier();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(WindowControlState value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<WindowControlState>(value),
    );
  }

  @override
  bool operator ==(Object other) {
    return other is WindowControlNotifierProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$windowControlNotifierHash() =>
    r'f7d906ee95b1e876337e6ebfe78ff16bc05266d4';

/// 桌面端窗体控制（最大化/最小化/关闭等）运行时能力。
///
/// 按原生窗口区分状态：[windowId] 为空表示主窗口，其余为弹窗窗口。

final class WindowControlNotifierFamily extends $Family
    with
        $ClassFamilyOverride<
          WindowControlNotifier,
          WindowControlState,
          WindowControlState,
          WindowControlState,
          WindowId?
        > {
  WindowControlNotifierFamily._()
    : super(
        retry: null,
        name: r'windowControlProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: false,
      );

  /// 桌面端窗体控制（最大化/最小化/关闭等）运行时能力。
  ///
  /// 按原生窗口区分状态：[windowId] 为空表示主窗口，其余为弹窗窗口。

  WindowControlNotifierProvider call(WindowId? windowId) =>
      WindowControlNotifierProvider._(argument: windowId, from: this);

  @override
  String toString() => r'windowControlProvider';
}

/// 桌面端窗体控制（最大化/最小化/关闭等）运行时能力。
///
/// 按原生窗口区分状态：[windowId] 为空表示主窗口，其余为弹窗窗口。

abstract class _$WindowControlNotifier extends $Notifier<WindowControlState> {
  late final _$args = ref.$arg as WindowId?;
  WindowId? get windowId => _$args;

  WindowControlState build(WindowId? windowId);
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<WindowControlState, WindowControlState>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<WindowControlState, WindowControlState>,
              WindowControlState,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, () => build(_$args));
  }
}
