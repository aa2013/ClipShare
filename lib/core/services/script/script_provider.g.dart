// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'script_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// 自定义脚本服务：数据库读写、Lua 函数注册、脚本执行与同步操作记录。

@ProviderFor(ScriptsNotifier)
final scriptsProvider = ScriptsNotifierProvider._();

/// 自定义脚本服务：数据库读写、Lua 函数注册、脚本执行与同步操作记录。
final class ScriptsNotifierProvider
    extends $AsyncNotifierProvider<ScriptsNotifier, ScriptsState> {
  /// 自定义脚本服务：数据库读写、Lua 函数注册、脚本执行与同步操作记录。
  ScriptsNotifierProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'scriptsProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$scriptsNotifierHash();

  @$internal
  @override
  ScriptsNotifier create() => ScriptsNotifier();
}

String _$scriptsNotifierHash() => r'2838f31330c7ef6bb7f6b1966944ed52649f51de';

/// 自定义脚本服务：数据库读写、Lua 函数注册、脚本执行与同步操作记录。

abstract class _$ScriptsNotifier extends $AsyncNotifier<ScriptsState> {
  FutureOr<ScriptsState> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<AsyncValue<ScriptsState>, ScriptsState>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AsyncValue<ScriptsState>, ScriptsState>,
              AsyncValue<ScriptsState>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
