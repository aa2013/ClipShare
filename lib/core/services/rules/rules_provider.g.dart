// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'rules_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(RulesExecutorNotifier)
final rulesExecutorProvider = RulesExecutorNotifierProvider._();

final class RulesExecutorNotifierProvider
    extends $AsyncNotifierProvider<RulesExecutorNotifier, RuleState> {
  RulesExecutorNotifierProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'rulesExecutorProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$rulesExecutorNotifierHash();

  @$internal
  @override
  RulesExecutorNotifier create() => RulesExecutorNotifier();
}

String _$rulesExecutorNotifierHash() =>
    r'7cede5be663ede4d6954fba9027164174410d875';

abstract class _$RulesExecutorNotifier extends $AsyncNotifier<RuleState> {
  FutureOr<RuleState> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<AsyncValue<RuleState>, RuleState>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AsyncValue<RuleState>, RuleState>,
              AsyncValue<RuleState>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
