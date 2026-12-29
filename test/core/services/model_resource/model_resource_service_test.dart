import 'dart:io';
import 'dart:typed_data';

import 'package:clipshare/core/services/model_resource/enums/model_resource_id.dart';
import 'package:clipshare/core/services/model_resource/model_resource_service.dart';
import 'package:clipshare/core/services/model_resource/utils/model_root_path.dart';
import 'package:cross_file/cross_file.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter_test/flutter_test.dart';

/// 测试用文件：以本地路径包装成 PlatformFile，`xFile` 直接指向该路径以便真实拷贝。
base class _TestPlatformFile extends PlatformFile {
  _TestPlatformFile({required this.name, required String path}) : uri = Uri.file(path);

  @override
  final String name;

  @override
  final Uri uri;

  @override
  XFile get xFile => XFile(path!);

  @override
  int? lengthSync() => null;

  @override
  Future<int?> length() async => null;

  @override
  Future<Uint8List> readAsBytes() async => Uint8List(0);

  @override
  Stream<Uint8List> readAsByteStream() => const Stream.empty();
}

void main() {
  group('resolveModelRootPath', () {
    test('Windows 且可执行文件目录可写：使用该目录，资源随程序走', () {
      final root = resolveModelRootPath(
        windows: true,
        executableDir: r'C:\Apps\ClipShare',
        executableWritable: true,
        documentsPath: r'C:\Users\me\Documents',
      );

      expect(root, r'C:\Apps\ClipShare');
    });

    test('Windows 且可执行文件目录不可写：回退文档目录', () {
      final root = resolveModelRootPath(
        windows: true,
        executableDir: r'C:\Program Files\ClipShare',
        executableWritable: false,
        documentsPath: r'C:\Users\me\Documents',
      );

      expect(root, r'C:\Users\me\Documents');
    });

    test('非 Windows：无论可写与否都使用文档目录', () {
      for (final writable in [true, false]) {
        final root = resolveModelRootPath(
          windows: false,
          executableDir: '/opt/clipshare',
          executableWritable: writable,
          documentsPath: '/home/me/Documents',
        );

        expect(root, '/home/me/Documents');
      }
    });
  });

  group('ModelResourceService', () {
    late Directory rootDir;
    late ModelResourceService service;

    setUp(() async {
      rootDir = await Directory.systemTemp.createTemp('model_resource_test');
      service = ModelResourceService(loadRootPath: () async => rootDir.path);
    });

    tearDown(() async {
      if (await rootDir.exists()) {
        await rootDir.delete(recursive: true);
      }
    });

    /// 写入指定资源目录下的文件，模拟已安装或部分安装状态。
    Future<void> writeResourceFile(String name, {int length = 1}) async {
      final dir = Directory('${rootDir.path}/${ModelResourceId.jieba.dirName}');
      await dir.create(recursive: true);
      await File('${dir.path}/$name').writeAsBytes(List.filled(length, 0));
    }

    test('资源目录在根目录下按子目录名解析', () async {
      final dirPath = await service.resolveDirPath(ModelResourceId.jieba);

      expect(dirPath, endsWith(ModelResourceId.jieba.dirName));
      expect(dirPath, startsWith(rootDir.path));
    });

    test('必需文件缺失时视为未安装，并报告各文件状态', () async {
      await writeResourceFile(ModelResourceId.jieba.requiredFiles.first, length: 3);

      final status = await service.checkStatus(ModelResourceId.jieba);

      expect(status.installed, isFalse);
      expect(status.files.length, ModelResourceId.jieba.requiredFiles.length);
      final first = status.files.first;
      expect(first.exists, isTrue);
      expect(first.size, 3);
      final missing = status.files.where((file) => !file.exists);
      expect(missing.length, ModelResourceId.jieba.requiredFiles.length - 1);
      expect(missing.every((file) => file.size == 0), isTrue);
      expect(status.totalSize, 3);
    });

    test('必需文件齐全时视为已安装', () async {
      for (final name in ModelResourceId.jieba.requiredFiles) {
        await writeResourceFile(name);
      }

      final status = await service.checkStatus(ModelResourceId.jieba);

      expect(status.installed, isTrue);
      expect(status.totalSize, ModelResourceId.jieba.requiredFiles.length);
    });

    test('清除只删除声明的必需文件，保留目录与其他文件', () async {
      for (final name in ModelResourceId.jieba.requiredFiles) {
        await writeResourceFile(name);
      }
      await writeResourceFile('user_note.txt');

      final success = await service.removeFiles(ModelResourceId.jieba);

      expect(success, isTrue);
      final dir = Directory('${rootDir.path}/${ModelResourceId.jieba.dirName}');
      expect(await dir.exists(), isTrue);
      expect(await File('${dir.path}/user_note.txt').exists(), isTrue);
      for (final name in ModelResourceId.jieba.requiredFiles) {
        expect(await File('${dir.path}/$name').exists(), isFalse);
      }
    });

    test('导入只接受必需文件名，返回实际导入数量', () async {
      final sourceDir = await Directory.systemTemp.createTemp('model_resource_src');
      addTearDown(() => sourceDir.delete(recursive: true));
      final requiredName = ModelResourceId.jieba.requiredFiles.first;
      final accepted = File('${sourceDir.path}/$requiredName');
      await accepted.writeAsBytes([1, 2, 3]);
      final rejected = File('${sourceDir.path}/other.txt');
      await rejected.writeAsBytes([9]);

      final imported = await service.importFiles(ModelResourceId.jieba, [
        _TestPlatformFile(name: requiredName, path: accepted.path),
        _TestPlatformFile(name: 'other.txt', path: rejected.path),
      ]);

      expect(imported, 1);
      final status = await service.checkStatus(ModelResourceId.jieba);
      final target = status.files.firstWhere((file) => file.name == requiredName);
      expect(target.exists, isTrue);
      expect(target.size, 3);
    });
  });
}
