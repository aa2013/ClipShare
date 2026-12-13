// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'popup_windows_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// 桌面多窗口弹窗的槽位管理。
///
/// 弹窗首次打开时创建原生窗口并常驻，之后只隐藏/显示，保留页面状态；
/// 点击原生关闭按钮同样收敛为隐藏，只有应用退出才销毁窗口。

@ProviderFor(PopupWindows)
final popupWindowsProvider = PopupWindowsProvider._();

/// 桌面多窗口弹窗的槽位管理。
///
/// 弹窗首次打开时创建原生窗口并常驻，之后只隐藏/显示，保留页面状态；
/// 点击原生关闭按钮同样收敛为隐藏，只有应用退出才销毁窗口。
final class PopupWindowsProvider
    extends $NotifierProvider<PopupWindows, Map<PopupKind, PopupWindowSlot>> {
  /// 桌面多窗口弹窗的槽位管理。
  ///
  /// 弹窗首次打开时创建原生窗口并常驻，之后只隐藏/显示，保留页面状态；
  /// 点击原生关闭按钮同样收敛为隐藏，只有应用退出才销毁窗口。
  PopupWindowsProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'popupWindowsProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$popupWindowsHash();

  @$internal
  @override
  PopupWindows create() => PopupWindows();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(Map<PopupKind, PopupWindowSlot> value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<Map<PopupKind, PopupWindowSlot>>(
        value,
      ),
    );
  }
}

String _$popupWindowsHash() => r'de16f0a563e1a34b19014bf39fe287d23d0ad0c0';

/// 桌面多窗口弹窗的槽位管理。
///
/// 弹窗首次打开时创建原生窗口并常驻，之后只隐藏/显示，保留页面状态；
/// 点击原生关闭按钮同样收敛为隐藏，只有应用退出才销毁窗口。

abstract class _$PopupWindows
    extends $Notifier<Map<PopupKind, PopupWindowSlot>> {
  Map<PopupKind, PopupWindowSlot> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref =
        this.ref
            as $Ref<
              Map<PopupKind, PopupWindowSlot>,
              Map<PopupKind, PopupWindowSlot>
            >;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<
                Map<PopupKind, PopupWindowSlot>,
                Map<PopupKind, PopupWindowSlot>
              >,
              Map<PopupKind, PopupWindowSlot>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
