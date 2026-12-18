// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'rules_page_tab_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// 规则页当前页签，供历史脚本管理等入口跨页面切换到指定页签。

@ProviderFor(RulesPageTabNotifier)
final rulesPageTabProvider = RulesPageTabNotifierProvider._();

/// 规则页当前页签，供历史脚本管理等入口跨页面切换到指定页签。
final class RulesPageTabNotifierProvider
    extends $NotifierProvider<RulesPageTabNotifier, RulesPageTab> {
  /// 规则页当前页签，供历史脚本管理等入口跨页面切换到指定页签。
  RulesPageTabNotifierProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'rulesPageTabProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$rulesPageTabNotifierHash();

  @$internal
  @override
  RulesPageTabNotifier create() => RulesPageTabNotifier();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(RulesPageTab value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<RulesPageTab>(value),
    );
  }
}

String _$rulesPageTabNotifierHash() =>
    r'e734be3d646959df9e796e129a037a34c6cff092';

/// 规则页当前页签，供历史脚本管理等入口跨页面切换到指定页签。

abstract class _$RulesPageTabNotifier extends $Notifier<RulesPageTab> {
  RulesPageTab build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<RulesPageTab, RulesPageTab>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<RulesPageTab, RulesPageTab>,
              RulesPageTab,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
