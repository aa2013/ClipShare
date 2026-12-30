import 'dart:io';
import 'dart:typed_data';

import 'package:clipshare/core/services/model_resource/enums/model_resource_id.dart';
import 'package:clipshare/core/services/model_resource/model_resource_service.dart';
import 'package:clipshare/core/services/ocr/ocr_service.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('OcrService', () {
    late Directory rootDir;
    late OcrService service;

    setUp(() async {
      rootDir = await Directory.systemTemp.createTemp('ocr_service_test');
      service = OcrService(
        resourceService: ModelResourceService(loadRootPath: () async => rootDir.path),
      );
    });

    tearDown(() async {
      await service.dispose();
      if (await rootDir.exists()) {
        await rootDir.delete(recursive: true);
      }
    });

    test('模型目录位于模型根目录下的 ppocr 子目录', () async {
      final dirPath = await service.resolveModelDirPath();

      expect(dirPath, startsWith(rootDir.path));
      expect(dirPath, endsWith(ModelResourceId.ppocr.dirName));
    });

    test('初始未加载模型', () {
      expect(service.isLoaded, isFalse);
    });

    test('模型文件缺失时加载失败，且不留下已加载状态', () async {
      expect(service.ensureLoaded(), throwsStateError);
      await Future<void>.delayed(Duration.zero);

      expect(service.isLoaded, isFalse);
    });

    test('模型文件缺失时识别抛出状态错误', () async {
      expect(service.recognize(Uint8List(0)), throwsStateError);
    });

    test('模型文件齐全时进入加载流程而非报缺文件错误', () async {
      final dir = Directory('${rootDir.path}/${ModelResourceId.ppocr.dirName}');
      await dir.create(recursive: true);
      for (final name in ModelResourceId.ppocr.requiredFiles) {
        await File('${dir.path}/$name').writeAsBytes([0]);
      }

      // 文件齐全后错误来自模型会话创建，而非缺文件校验。
      final error = await service.ensureLoaded().then<Object?>((_) => null, onError: (Object err) => err);

      expect(error, isNotNull);
      expect(error.toString(), isNot(contains('model files are missing')));
      expect(service.isLoaded, isFalse);
    });
  });
}
