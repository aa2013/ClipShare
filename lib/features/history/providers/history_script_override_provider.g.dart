// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'history_script_override_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// 脚本临时结果覆盖存储。
///
/// 只存在内存中，不修改历史列表的数据库快照；列表刷新导致记录离开内存时由
/// 对应列表数据源清理对应 id。

@ProviderFor(HistoryScriptOverridesNotifier)
final historyScriptOverridesProvider =
    HistoryScriptOverridesNotifierProvider._();

/// 脚本临时结果覆盖存储。
///
/// 只存在内存中，不修改历史列表的数据库快照；列表刷新导致记录离开内存时由
/// 对应列表数据源清理对应 id。
final class HistoryScriptOverridesNotifierProvider
    extends
        $NotifierProvider<
          HistoryScriptOverridesNotifier,
          HistoryScriptOverrideMap
        > {
  /// 脚本临时结果覆盖存储。
  ///
  /// 只存在内存中，不修改历史列表的数据库快照；列表刷新导致记录离开内存时由
  /// 对应列表数据源清理对应 id。
  HistoryScriptOverridesNotifierProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'historyScriptOverridesProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$historyScriptOverridesNotifierHash();

  @$internal
  @override
  HistoryScriptOverridesNotifier create() => HistoryScriptOverridesNotifier();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(HistoryScriptOverrideMap value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<HistoryScriptOverrideMap>(value),
    );
  }
}

String _$historyScriptOverridesNotifierHash() =>
    r'b635c36d32cb28add1a93fad88a338a8c2820382';

/// 脚本临时结果覆盖存储。
///
/// 只存在内存中，不修改历史列表的数据库快照；列表刷新导致记录离开内存时由
/// 对应列表数据源清理对应 id。

abstract class _$HistoryScriptOverridesNotifier
    extends $Notifier<HistoryScriptOverrideMap> {
  HistoryScriptOverrideMap build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref =
        this.ref as $Ref<HistoryScriptOverrideMap, HistoryScriptOverrideMap>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<HistoryScriptOverrideMap, HistoryScriptOverrideMap>,
              HistoryScriptOverrideMap,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
