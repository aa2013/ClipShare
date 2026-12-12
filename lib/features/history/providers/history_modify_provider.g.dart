// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'history_modify_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// 历史记录内容修改服务：写库、登记并推送更新操作、通知列表刷新。
/// 供详情抽屉与小屏修改内容页共用。

@ProviderFor(HistoryModifyNotifier)
final historyModifyProvider = HistoryModifyNotifierProvider._();

/// 历史记录内容修改服务：写库、登记并推送更新操作、通知列表刷新。
/// 供详情抽屉与小屏修改内容页共用。
final class HistoryModifyNotifierProvider
    extends $NotifierProvider<HistoryModifyNotifier, void> {
  /// 历史记录内容修改服务：写库、登记并推送更新操作、通知列表刷新。
  /// 供详情抽屉与小屏修改内容页共用。
  HistoryModifyNotifierProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'historyModifyProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$historyModifyNotifierHash();

  @$internal
  @override
  HistoryModifyNotifier create() => HistoryModifyNotifier();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(void value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<void>(value),
    );
  }
}

String _$historyModifyNotifierHash() =>
    r'bfd392dbe4340622cf71a758d45239814670c51c';

/// 历史记录内容修改服务：写库、登记并推送更新操作、通知列表刷新。
/// 供详情抽屉与小屏修改内容页共用。

abstract class _$HistoryModifyNotifier extends $Notifier<void> {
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
