// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'history_locator_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// 历史定位态状态源：按窗口隔离，负责目标校验、原始时间线窗口加载与增量更新。

@ProviderFor(HistoryLocatorNotifier)
final historyLocatorProvider = HistoryLocatorNotifierFamily._();

/// 历史定位态状态源：按窗口隔离，负责目标校验、原始时间线窗口加载与增量更新。
final class HistoryLocatorNotifierProvider
    extends $NotifierProvider<HistoryLocatorNotifier, HistoryLocatorState> {
  /// 历史定位态状态源：按窗口隔离，负责目标校验、原始时间线窗口加载与增量更新。
  HistoryLocatorNotifierProvider._({
    required HistoryLocatorNotifierFamily super.from,
    required WindowId? super.argument,
  }) : super(
         retry: null,
         name: r'historyLocatorProvider',
         isAutoDispose: false,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$historyLocatorNotifierHash();

  @override
  String toString() {
    return r'historyLocatorProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  HistoryLocatorNotifier create() => HistoryLocatorNotifier();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(HistoryLocatorState value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<HistoryLocatorState>(value),
    );
  }

  @override
  bool operator ==(Object other) {
    return other is HistoryLocatorNotifierProvider &&
        other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$historyLocatorNotifierHash() =>
    r'daad2d6ad54a7edb3fb7d0153a80b3eca2e84859';

/// 历史定位态状态源：按窗口隔离，负责目标校验、原始时间线窗口加载与增量更新。

final class HistoryLocatorNotifierFamily extends $Family
    with
        $ClassFamilyOverride<
          HistoryLocatorNotifier,
          HistoryLocatorState,
          HistoryLocatorState,
          HistoryLocatorState,
          WindowId?
        > {
  HistoryLocatorNotifierFamily._()
    : super(
        retry: null,
        name: r'historyLocatorProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: false,
      );

  /// 历史定位态状态源：按窗口隔离，负责目标校验、原始时间线窗口加载与增量更新。

  HistoryLocatorNotifierProvider call(WindowId? windowId) =>
      HistoryLocatorNotifierProvider._(argument: windowId, from: this);

  @override
  String toString() => r'historyLocatorProvider';
}

/// 历史定位态状态源：按窗口隔离，负责目标校验、原始时间线窗口加载与增量更新。

abstract class _$HistoryLocatorNotifier extends $Notifier<HistoryLocatorState> {
  late final _$args = ref.$arg as WindowId?;
  WindowId? get windowId => _$args;

  HistoryLocatorState build(WindowId? windowId);
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<HistoryLocatorState, HistoryLocatorState>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<HistoryLocatorState, HistoryLocatorState>,
              HistoryLocatorState,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, () => build(_$args));
  }
}
