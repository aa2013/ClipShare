// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'ocr_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// 全局唯一的 OCR 服务实例。
///
/// keepAlive 保证模型会话常驻，避免每次识别都重新加载 ONNX 模型。

@ProviderFor(ocrService)
final ocrServiceProvider = OcrServiceProvider._();

/// 全局唯一的 OCR 服务实例。
///
/// keepAlive 保证模型会话常驻，避免每次识别都重新加载 ONNX 模型。

final class OcrServiceProvider
    extends $FunctionalProvider<OcrService, OcrService, OcrService>
    with $Provider<OcrService> {
  /// 全局唯一的 OCR 服务实例。
  ///
  /// keepAlive 保证模型会话常驻，避免每次识别都重新加载 ONNX 模型。
  OcrServiceProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'ocrServiceProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$ocrServiceHash();

  @$internal
  @override
  $ProviderElement<OcrService> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  OcrService create(Ref ref) {
    return ocrService(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(OcrService value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<OcrService>(value),
    );
  }
}

String _$ocrServiceHash() => r'b4705b166dfa2460cc34f0b432b08f7713406ec8';
