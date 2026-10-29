import 'dart:io';

import 'package:clipshare/core/services/transport/client/storage/web_dav_client.dart';
import 'package:clipshare/shared/models/storage/web_dav_config.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fakes/test_web_dav_server.dart';

void main() {
  group('WebDAV uploadFile createDir fallback', () {
    late TestWebDavServer webDavServer;
    late WebDAVClient client;

    setUp(() async {
      webDavServer = TestWebDavServer();
      await webDavServer.start();
      await webDavServer.createDirectory('/clipshare');
      client = WebDAVClient(
        WebDAVConfig(
          server: webDavServer.uri.toString(),
          username: 'tester',
          password: 'secret',
          baseDir: '/clipshare',
          displayName: 'test-webdav-upload-fallback',
        ),
      );
    });

    tearDown(() async {
      await webDavServer.dispose();
    });

    test('failed direct file upload cascades directories before retrying', () async {
      const path = '/upload/fallback/files/file.txt';
      webDavServer.failPutOnce('/clipshare$path');
      final tempDir = await Directory.systemTemp.createTemp('clipshare_upload_');
      addTearDown(() => tempDir.delete(recursive: true));
      final localFile = File('${tempDir.path}/source.txt');
      await localFile.writeAsString('upload');

      expect(
        await client.uploadFile(path, localFile.path, createDir: true),
        isTrue,
      );

      expect(webDavServer.requests, <String>[
        'PUT /clipshare/upload/fallback/files/file.txt',
        'MKCOL /clipshare/upload/fallback/files',
        'PROPFIND /clipshare/upload/fallback/files',
        'MKCOL /clipshare/upload',
        'MKCOL /clipshare/upload/fallback',
        'MKCOL /clipshare/upload/fallback/files',
        'PUT /clipshare/upload/fallback/files/file.txt',
      ]);
    });

    test('uploadFile without createDir keeps direct upload failure', () async {
      const path = '/upload/no-fallback/file.txt';
      webDavServer.failPutOnce('/clipshare$path');
      final tempDir = await Directory.systemTemp.createTemp('clipshare_upload_');
      addTearDown(() => tempDir.delete(recursive: true));
      final localFile = File('${tempDir.path}/source.txt');
      await localFile.writeAsString('upload');

      expect(await client.uploadFile(path, localFile.path), isFalse);

      expect(webDavServer.requests, <String>[
        'PUT /clipshare/upload/no-fallback/file.txt',
      ]);
    });
  });
}
