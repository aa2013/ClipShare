// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'history_script_execution_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// 历史记录上的脚本执行编排与执行中状态管理。
///
/// 状态按历史 id 维度记录，卡片与菜单据此展示执行中效果并禁用脚本子菜单；
/// 异步结果返回后按脚本的 persist 标记写库或写入临时覆盖。

@ProviderFor(HistoryScriptExecutionNotifier)
final historyScriptExecutionProvider =
    HistoryScriptExecutionNotifierProvider._();

/// 历史记录上的脚本执行编排与执行中状态管理。
///
/// 状态按历史 id 维度记录，卡片与菜单据此展示执行中效果并禁用脚本子菜单；
/// 异步结果返回后按脚本的 persist 标记写库或写入临时覆盖。
final class HistoryScriptExecutionNotifierProvider
    extends
        $NotifierProvider<
          HistoryScriptExecutionNotifier,
          Map<int, HistoryScriptRunInfo>
        > {
  /// 历史记录上的脚本执行编排与执行中状态管理。
  ///
  /// 状态按历史 id 维度记录，卡片与菜单据此展示执行中效果并禁用脚本子菜单；
  /// 异步结果返回后按脚本的 persist 标记写库或写入临时覆盖。
  HistoryScriptExecutionNotifierProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'historyScriptExecutionProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$historyScriptExecutionNotifierHash();

  @$internal
  @override
  HistoryScriptExecutionNotifier create() => HistoryScriptExecutionNotifier();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(Map<int, HistoryScriptRunInfo> value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<Map<int, HistoryScriptRunInfo>>(
        value,
      ),
    );
  }
}

String _$historyScriptExecutionNotifierHash() =>
    r'0163e8a3e9826f300a5befe7877470139106b5fb';

/// 历史记录上的脚本执行编排与执行中状态管理。
///
/// 状态按历史 id 维度记录，卡片与菜单据此展示执行中效果并禁用脚本子菜单；
/// 异步结果返回后按脚本的 persist 标记写库或写入临时覆盖。

abstract class _$HistoryScriptExecutionNotifier
    extends $Notifier<Map<int, HistoryScriptRunInfo>> {
  Map<int, HistoryScriptRunInfo> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref =
        this.ref
            as $Ref<
              Map<int, HistoryScriptRunInfo>,
              Map<int, HistoryScriptRunInfo>
            >;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<
                Map<int, HistoryScriptRunInfo>,
                Map<int, HistoryScriptRunInfo>
              >,
              Map<int, HistoryScriptRunInfo>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
