import 'package:clipshare/core/services/model_resource/model_resource_provider.dart';
import 'package:clipshare/core/services/ocr/ocr_service.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'ocr_provider.g.dart';

@Riverpod(keepAlive: true)
OcrService ocrService(Ref ref) {
  final service = OcrService(
    resourceService: ref.watch(modelResourceServiceProvider),
  );
  ref.onDispose(service.dispose);
  return service;
}
