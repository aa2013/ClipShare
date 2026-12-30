// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'history_ocr_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// 历史图片文字识别编排：串行执行识别请求、维护进行中的记录 id、写回结果。
///
/// 识别只在本机采集或用户手动触发时执行，同步接收端从不识别图片。

@ProviderFor(HistoryOcrNotifier)
final historyOcrProvider = HistoryOcrNotifierProvider._();

/// 历史图片文字识别编排：串行执行识别请求、维护进行中的记录 id、写回结果。
///
/// 识别只在本机采集或用户手动触发时执行，同步接收端从不识别图片。
final class HistoryOcrNotifierProvider
    extends $NotifierProvider<HistoryOcrNotifier, Set<int>> {
  /// 历史图片文字识别编排：串行执行识别请求、维护进行中的记录 id、写回结果。
  ///
  /// 识别只在本机采集或用户手动触发时执行，同步接收端从不识别图片。
  HistoryOcrNotifierProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'historyOcrProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$historyOcrNotifierHash();

  @$internal
  @override
  HistoryOcrNotifier create() => HistoryOcrNotifier();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(Set<int> value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<Set<int>>(value),
    );
  }
}

String _$historyOcrNotifierHash() =>
    r'343ead73871608300e177bb21ffd1fe8410780e6';

/// 历史图片文字识别编排：串行执行识别请求、维护进行中的记录 id、写回结果。
///
/// 识别只在本机采集或用户手动触发时执行，同步接收端从不识别图片。

abstract class _$HistoryOcrNotifier extends $Notifier<Set<int>> {
  Set<int> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<Set<int>, Set<int>>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<Set<int>, Set<int>>,
              Set<int>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
