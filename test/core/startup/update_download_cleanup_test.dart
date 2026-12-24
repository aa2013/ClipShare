import 'dart:io';

import 'package:clipshare/core/startup/update_download_cleanup.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('启动清理递归删除更新下载目录及内部文件', () async {
    final root = await Directory.systemTemp.createTemp('clipshare_update_cleanup_');
    addTearDown(() async {
      if (await root.exists()) {
        await root.delete(recursive: true);
      }
    });
    final nested = Directory('${root.path}${Platform.pathSeparator}nested');
    await nested.create(recursive: true);
    await File('${nested.path}${Platform.pathSeparator}update.zip').writeAsString('data');

    await clearUpdateDownloadDir(root.path);

    expect(await root.exists(), isFalse);
  });

  test('更新下载目录不存在时清理直接返回', () async {
    final root = await Directory.systemTemp.createTemp('clipshare_update_missing_');
    final target = '${root.path}${Platform.pathSeparator}missing';
    addTearDown(() async {
      if (await root.exists()) {
        await root.delete(recursive: true);
      }
    });

    await clearUpdateDownloadDir(target);

    expect(await Directory(target).exists(), isFalse);
  });
}
