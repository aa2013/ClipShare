import 'dart:io';

import 'package:clipshare/core/services/transport/client/storage/web_dav_client.dart';
import 'package:clipshare/shared/models/storage/web_dav_config.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fakes/test_web_dav_server.dart';

void main() {
  group('WebDAV list 公开路径约定', () {
    late TestWebDavServer server;
    late WebDAVClient client;

    setUp(() async {
      server = TestWebDavServer();
      await server.start();
      await server.createDirectory('/clipshare');
      await server.createDirectory('/clipshare/backup');
      await server.writeBytes('/clipshare/backup/backup-1.zip', [1, 2, 3]);
      client = WebDAVClient(
        WebDAVConfig(
          server: server.uri.toString(),
          username: 'tester',
          password: 'secret',
          baseDir: '/clipshare',
          displayName: 'test-webdav-list-path',
        ),
      );
    });

    tearDown(() async {
      await server.dispose();
    });

    test('list 返回相对 baseDir 的公开路径，可直接回灌读取', () async {
      final items = await client.list(path: 'backup');

      expect(items.map((item) => item.path), <String>['backup/backup-1.zip']);
      // 公开路径可直接用于后续读取，不再需要调用方拼 baseDir
      expect(await client.readFileBytes(items.single.path), <int>[1, 2, 3]);
    });

    test('目录项路径同样相对 baseDir 且以 / 结尾', () async {
      final items = await client.list(path: '');

      expect(items.map((item) => item.path), <String>['backup/']);
      expect(items.single.name, 'backup');
    });

    test('带前导 / 的公开路径（文件浏览器路径空间）同样可用', () async {
      final items = await client.list(path: '/backup');

      expect(items.map((item) => item.path), <String>['backup/backup-1.zip']);
    });

    test('baseDir 内存在同名目录时不会误删公开路径首段', () async {
      await server.createDirectory('/clipshare/clipshare');
      await server.writeBytes('/clipshare/clipshare/a.zip', [9]);

      final items = await client.list(path: 'clipshare');

      expect(items.map((item) => item.path), <String>['clipshare/a.zip']);
      expect(await client.readFileBytes('clipshare/a.zip'), <int>[9]);
    });
  });

  group('WebDAV baseDir 为根目录', () {
    late TestWebDavServer server;
    late WebDAVClient client;

    setUp(() async {
      server = TestWebDavServer();
      await server.start();
      await server.createDirectory('/backup');
      await server.writeBytes('/backup/a.zip', [4]);
      client = WebDAVClient(
        WebDAVConfig(
          server: server.uri.toString(),
          username: 'tester',
          password: 'secret',
          baseDir: '/',
          displayName: 'test-webdav-root-basedir',
        ),
      );
    });

    tearDown(() async {
      await server.dispose();
    });

    test('根目录列举与读取均使用公开路径', () async {
      final rootItems = await client.list(path: '');
      expect(rootItems.map((item) => item.path), <String>['backup/']);

      final items = await client.list(path: '/backup');
      expect(items.map((item) => item.path), <String>['backup/a.zip']);
      expect(await client.readFileBytes('backup/a.zip'), <int>[4]);
    });
  });

  group('WebDAV 服务端 URL 带路径前缀', () {
    late TestWebDavServer server;
    late WebDAVClient client;

    setUp(() async {
      server = TestWebDavServer(pathPrefix: '/remote.php/dav/files/tester');
      await server.start();
      await server.createDirectory('/clipshare/backup');
      await server.writeBytes('/clipshare/backup/a.zip', [5]);
      client = WebDAVClient(
        WebDAVConfig(
          server: server.uri.toString(),
          username: 'tester',
          password: 'secret',
          baseDir: '/clipshare',
          displayName: 'test-webdav-server-prefix',
        ),
      );
    });

    tearDown(() async {
      await server.dispose();
    });

    test('服务器路径前缀被剥掉，输出仍是相对 baseDir 的公开路径', () async {
      final items = await client.list(path: 'backup');

      expect(items.map((item) => item.path), <String>['backup/a.zip']);
      expect(await client.readFileBytes(items.single.path), <int>[5]);
    });
  });

  group('WebDAV baseDir 特殊字符', () {
    // 配置与目录一律明文；服务端 href 可能保留 sub-delims、字面百分号按原样存储
    const cases = [
      ('/备份 目录', '中文与空格'),
      ('/发票 #1', '路径含 #'),
      ('/%41', '含字面百分号'),
      ('/a@b', '含 @（href 保留未转义）'),
    ];

    for (final (baseDir, label) in cases) {
      test('$label 的 baseDir 可正确匹配与回灌', () async {
        final server = TestWebDavServer();
        await server.start();
        addTearDown(server.dispose);
        await server.createDirectory('$baseDir/backup');
        await server.writeBytes('$baseDir/backup/备份 a.zip', [6]);
        final client = WebDAVClient(
          WebDAVConfig(
            server: server.uri.toString(),
            username: 'tester',
            password: 'secret',
            baseDir: baseDir,
            displayName: 'test-webdav-special-base-dir',
          ),
        );

        final items = await client.list(path: 'backup');

        expect(items, hasLength(1));
        expect(items.single.path, 'backup/备份 a.zip');
        expect(
          await client.readFileBytes('backup/${items.single.name}'),
          <int>[6],
        );
      });
    }
  });

  group('WebDAV 下载落地文件名', () {
    late TestWebDavServer server;
    late WebDAVClient client;
    late Directory tempDir;

    setUp(() async {
      server = TestWebDavServer();
      await server.start();
      await server.createDirectory('/clipshare/backup');
      await server.writeBytes('/clipshare/backup/备份 a.zip', [7]);
      client = WebDAVClient(
        WebDAVConfig(
          server: server.uri.toString(),
          username: 'tester',
          password: 'secret',
          baseDir: '/clipshare',
          displayName: 'test-webdav-download-name',
        ),
      );
      tempDir = await Directory.systemTemp.createTemp('clipshare_webdav_download_');
    });

    tearDown(() async {
      await server.dispose();
      if (tempDir.existsSync()) {
        tempDir.deleteSync(recursive: true);
      }
    });

    test('目录下载时按服务端资源名解码出本地文件名', () async {
      final items = await client.list(path: 'backup');
      expect(items.single.name, '备份 a.zip');

      final downloaded = await client.downloadFile(
        'backup/${items.single.name}',
        tempDir.path,
        isLocalDir: true,
      );

      expect(downloaded, isTrue);
      final localFile = File('${tempDir.path}/备份 a.zip');
      expect(localFile.existsSync(), isTrue);
      expect(localFile.readAsBytesSync(), <int>[7]);
    });
  });
}
