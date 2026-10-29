import 'dart:typed_data';

import 'package:clipshare/core/services/transport/client/storage/storage_client.dart';
import 'package:clipshare/shared/models/exception_info.dart';
import 'package:clipshare/shared/models/storage/storage_item.dart';
import 'package:clipshare/shared/utils/parallerl_task.dart';
import 'package:flutter_test/flutter_test.dart';

/// 只用于验证基类路径换算的存储客户端，其余能力不参与测试。
class _PathProbeStorageClient extends StorageClient {
  @override
  Future<ExceptionInfo?> testConnect() async => null;

  @override
  Future<List<StorageItem>> list({String path = '', bool recursive = false}) async => const [];

  @override
  Future<bool> isDirectory(String path) async => false;

  @override
  Future<bool> createDirectory(String path) async => false;

  @override
  Future<bool> deleteDirectory(String path) async => false;

  @override
  Future<bool> isFile(String path) async => false;

  @override
  Future<bool> createFile(
    String path,
    Uint8List bytes, {
    StorageProgressFunc? onProgress,
    bool createDir = false,
  }) async => false;

  @override
  Future<bool> uploadFile(
    String path,
    String localFilePath, {
    StorageProgressFunc? onProgress,
    bool createDir = false,
    CancelToken? cancelToken,
  }) async => false;

  @override
  Future<bool> downloadFile(
    String path,
    String localPath, {
    StorageProgressFunc? onProgress,
    bool isLocalDir = false,
    CancelToken? cancelToken,
  }) async => false;

  @override
  Future<List<int>?> readFileBytes(
    String path, {
    StorageProgressFunc? onProgress,
  }) async => null;

  @override
  Future<bool> deleteFile(String path) async => false;
}

void main() {
  group('对象存储 key 与公开路径互转', () {
    final client = _PathProbeStorageClient();

    test('公开路径拼成带 baseDir 的对象 key', () {
      expect(client.buildObjectStorageKey('backup/a.zip', baseDir: 'test3/'), 'test3/backup/a.zip');
      expect(client.buildObjectStorageKey('/backup/a.zip', baseDir: 'test3/'), 'test3/backup/a.zip');
      expect(client.buildObjectStorageKey('backup', baseDir: 'test3/', isDirectory: true), 'test3/backup/');
    });

    test('对象 key 转回公开路径后可直接回灌', () {
      const baseDir = 'test3/';
      for (final publicPath in ['backup/a.zip', 'a.zip', 'backup/sub/b.zip']) {
        final key = client.buildObjectStorageKey(publicPath, baseDir: baseDir);
        expect(
          client.publicPathFromObjectStorageKey(key, baseDir: baseDir),
          publicPath,
          reason: '往返后应等于原公开路径：$publicPath',
        );
      }
    });

    test('baseDir 内同名目录的首段不被误删', () {
      const baseDir = 'test3/';
      final key = client.buildObjectStorageKey('test3/a.zip', baseDir: baseDir);
      expect(key, 'test3/test3/a.zip');
      expect(client.publicPathFromObjectStorageKey(key, baseDir: baseDir), 'test3/a.zip');
    });
  });
}
