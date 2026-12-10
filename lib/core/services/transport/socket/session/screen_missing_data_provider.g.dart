// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'screen_missing_data_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// 亮屏补数触发服务：屏幕亮起时向在线已配对设备请求缺失数据。
///
/// 只覆盖"设备仍在线"的场景；断连设备在重连成功路径里已会补数，
/// 因此这里最多多发一次 reqMissingData，不会造成重复落库。
/// 是否启用由 [SessionNotifier.requestMissingData] 无参形式统一按
/// autoSyncMissingData 判定，本服务不做重复门控。

@ProviderFor(ScreenMissingDataNotifier)
final screenMissingDataProvider = ScreenMissingDataNotifierProvider._();

/// 亮屏补数触发服务：屏幕亮起时向在线已配对设备请求缺失数据。
///
/// 只覆盖"设备仍在线"的场景；断连设备在重连成功路径里已会补数，
/// 因此这里最多多发一次 reqMissingData，不会造成重复落库。
/// 是否启用由 [SessionNotifier.requestMissingData] 无参形式统一按
/// autoSyncMissingData 判定，本服务不做重复门控。
final class ScreenMissingDataNotifierProvider
    extends $NotifierProvider<ScreenMissingDataNotifier, void> {
  /// 亮屏补数触发服务：屏幕亮起时向在线已配对设备请求缺失数据。
  ///
  /// 只覆盖"设备仍在线"的场景；断连设备在重连成功路径里已会补数，
  /// 因此这里最多多发一次 reqMissingData，不会造成重复落库。
  /// 是否启用由 [SessionNotifier.requestMissingData] 无参形式统一按
  /// autoSyncMissingData 判定，本服务不做重复门控。
  ScreenMissingDataNotifierProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'screenMissingDataProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$screenMissingDataNotifierHash();

  @$internal
  @override
  ScreenMissingDataNotifier create() => ScreenMissingDataNotifier();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(void value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<void>(value),
    );
  }
}

String _$screenMissingDataNotifierHash() =>
    r'b1c694156a72bdaa84b3745dc2e28e138603282a';

/// 亮屏补数触发服务：屏幕亮起时向在线已配对设备请求缺失数据。
///
/// 只覆盖"设备仍在线"的场景；断连设备在重连成功路径里已会补数，
/// 因此这里最多多发一次 reqMissingData，不会造成重复落库。
/// 是否启用由 [SessionNotifier.requestMissingData] 无参形式统一按
/// autoSyncMissingData 判定，本服务不做重复门控。

abstract class _$ScreenMissingDataNotifier extends $Notifier<void> {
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
