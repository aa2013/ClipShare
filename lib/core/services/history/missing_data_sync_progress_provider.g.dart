// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'missing_data_sync_progress_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
///缺失数据补数进度服务：按设备记录批次进度，展示时聚合
///完成条目冻结不移除，待全部设备完成后整表清除
///处理者无需感知本服务的存在。
///数据可能高频到达，按固定间隔防抖更新状态，避免 UI 过频重建。

@ProviderFor(MissingDataSyncProgress)
final missingDataSyncProgressProvider = MissingDataSyncProgressProvider._();

///缺失数据补数进度服务：按设备记录批次进度，展示时聚合
///完成条目冻结不移除，待全部设备完成后整表清除
///处理者无需感知本服务的存在。
///数据可能高频到达，按固定间隔防抖更新状态，避免 UI 过频重建。
final class MissingDataSyncProgressProvider
    extends
        $NotifierProvider<
          MissingDataSyncProgress,
          MissingDataSyncProgressState
        > {
  ///缺失数据补数进度服务：按设备记录批次进度，展示时聚合
  ///完成条目冻结不移除，待全部设备完成后整表清除
  ///处理者无需感知本服务的存在。
  ///数据可能高频到达，按固定间隔防抖更新状态，避免 UI 过频重建。
  MissingDataSyncProgressProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'missingDataSyncProgressProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$missingDataSyncProgressHash();

  @$internal
  @override
  MissingDataSyncProgress create() => MissingDataSyncProgress();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(MissingDataSyncProgressState value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<MissingDataSyncProgressState>(value),
    );
  }
}

String _$missingDataSyncProgressHash() =>
    r'b7ff612e8cfe3965e3f42a8bc2b9636329e800a3';

///缺失数据补数进度服务：按设备记录批次进度，展示时聚合
///完成条目冻结不移除，待全部设备完成后整表清除
///处理者无需感知本服务的存在。
///数据可能高频到达，按固定间隔防抖更新状态，避免 UI 过频重建。

abstract class _$MissingDataSyncProgress
    extends $Notifier<MissingDataSyncProgressState> {
  MissingDataSyncProgressState build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref =
        this.ref
            as $Ref<MissingDataSyncProgressState, MissingDataSyncProgressState>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<
                MissingDataSyncProgressState,
                MissingDataSyncProgressState
              >,
              MissingDataSyncProgressState,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
