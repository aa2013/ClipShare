import 'dart:io';

import 'package:clipshare/features/file_transfer/utils/pending_file_resolver.dart';
import 'package:clipshare/shared/models/drop/external_file_entry.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('拖入路径解析为待发条目，文件夹保留为单条目', () async {
    final tempDir = await Directory.systemTemp.createTemp('pending_file_resolver_test');
    addTearDown(() => tempDir.delete(recursive: true));
    final separator = Platform.pathSeparator;
    final file = File('${tempDir.path}${separator}report.txt');
    await file.writeAsString('hello');
    final folder = Directory('${tempDir.path}${separator}album');
    await folder.create();

    final result = await resolvePendingFilesFromPaths([file.path, folder.path]);

    expect(result.failedCount, 0);
    expect(result.files, hasLength(2));
    final fileEntry = result.files[0];
    expect(fileEntry.filePath, file.path);
    expect(fileEntry.fileName, 'report.txt');
    expect(fileEntry.size, 5);
    expect(fileEntry.isDirectory, isFalse);
    final folderEntry = result.files[1];
    expect(folderEntry.filePath, folder.path);
    expect(folderEntry.fileName, 'album');
    expect(folderEntry.size, 0);
    expect(folderEntry.isDirectory, isTrue);
  });

  test('content uri 条目直接采用来源侧解析的文件名与大小，缺失信息按失败计数', () async {
    final result = await resolvePendingFiles([
      const ExternalFileEntry(path: 'content://media/1', isUri: true, fileName: 'photo.jpg', size: 2048),
    ]);

    expect(result.failedCount, 0);
    expect(result.files, hasLength(1));
    final uriEntry = result.files.first;
    expect(uriEntry.filePath, 'content://media/1');
    expect(uriEntry.isUri, isTrue);
    expect(uriEntry.fileName, 'photo.jpg');
    expect(uriEntry.size, 2048);

    final missing = await resolvePendingFiles([
      const ExternalFileEntry(path: 'content://media/2', isUri: true),
    ]);
    expect(missing.failedCount, 1);
    expect(missing.files, isEmpty);
  });
}
