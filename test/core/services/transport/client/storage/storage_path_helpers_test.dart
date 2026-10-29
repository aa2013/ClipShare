import 'dart:io';

import 'package:clipshare/core/services/transport/client/storage/storage_client.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('decodeStorageName', () {
    test('百分号编码的名字解为明文', () {
      expect(decodeStorageName('%E5%8F%91%E7%A5%A8'), '发票');
      expect(decodeStorageName('a%20b.zip'), 'a b.zip');
    });

    test('明文与非法百分号序列保持原样', () {
      expect(decodeStorageName('backup'), 'backup');
      expect(decodeStorageName('a%b.txt'), 'a%b.txt');
      // 非 UTF-8 的百分号序列（旧服务器 Latin-1 文件名）不能抛异常
      expect(decodeStorageName('caf%E9.zip'), 'caf%E9.zip');
      expect(decodeStorageName('%E5%8F'), '%E5%8F');
    });
  });

  group('joinLocalDownloadPath', () {
    const localDir = '/storage/emulated/0/ClipShare';

    test('目录时拼接存储对象文件名', () {
      expect(
        joinLocalDownloadPath(localDir, 'backup/a.zip'),
        '$localDir${Platform.pathSeparator}a.zip',
      );
    });

    test('目录带尾分隔符时不产生重复分隔符', () {
      expect(
        joinLocalDownloadPath('$localDir/', 'a.zip'),
        '$localDir${Platform.pathSeparator}a.zip',
      );
    });

    test('本地绝对路径保留开头的 /', () {
      // 本地路径不能走存储路径归一化，否则 Android 上会被去掉开头的 /
      expect(joinLocalDownloadPath(localDir, 'a.zip').startsWith(localDir), isTrue);
    });
  });
}
