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

  test('发送时展开文件夹条目为文件明细并保留相对目录层级', () async {
    final tempDir = await Directory.systemTemp.createTemp('pending_file_expand_test');
    addTearDown(() => tempDir.delete(recursive: true));
    final separator = Platform.pathSeparator;
    final folder = Directory('${tempDir.path}${separator}album');
    final nested = Directory('${folder.path}${separator}2026');
    await nested.create(recursive: true);
    final rootFile = File('${folder.path}${separator}a.txt');
    await rootFile.writeAsString('a');
    final nestedFile = File('${nested.path}${separator}b.txt');
    await nestedFile.writeAsString('bb');
    final singleFile = File('${tempDir.path}${separator}c.txt');
    await singleFile.writeAsString('ccc');

    final result = await resolvePendingFilesFromPaths([folder.path, singleFile.path]);
    final expanded = await expandPendingFiles(result.files);

    expect(expanded, hasLength(3));
    final expandedRoot = expanded.firstWhere((item) => item.fileName == 'a.txt');
    expect(expandedRoot.filePath, rootFile.path);
    expect(expandedRoot.size, 1);
    expect(expandedRoot.relativeDirs, ['album']);
    final expandedNested = expanded.firstWhere((item) => item.fileName == 'b.txt');
    expect(expandedNested.filePath, nestedFile.path);
    expect(expandedNested.size, 2);
    expect(expandedNested.relativeDirs, ['album', '2026']);
    final expandedSingle = expanded.firstWhere((item) => item.fileName == 'c.txt');
    expect(expandedSingle.filePath, singleFile.path);
    expect(expandedSingle.relativeDirs, isEmpty);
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
