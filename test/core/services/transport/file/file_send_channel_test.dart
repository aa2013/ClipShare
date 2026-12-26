import 'dart:async';
import 'dart:io';

import 'package:clipshare/core/services/transport/file/sender/file_send_channel.dart';
import 'package:clipshare/shared/utils/parallerl_task.dart';
import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';

Stream<List<int>> _byteStream(List<List<int>> chunks) async* {
  for (final chunk in chunks) {
    yield chunk;
  }
}

/// 写入临时文件并注册清理，返回文件路径
Future<String> _createTempFile(String name, List<int> bytes) async {
  final tempDir = await Directory.systemTemp.createTemp('clipshare_file_test');
  final file = File('${tempDir.path}/$name');
  await file.writeAsBytes(bytes);
  addTearDown(() async => tempDir.delete(recursive: true));
  return file.path;
}

void main() {
  group('trackFileStream', () {
    test('accumulates progress and passes bytes through', () async {
      final source = _byteStream([
        [1, 2, 3],
        [4, 5],
      ]);
      final received = <int>[];
      final progress = <int>[];
      final tracked = trackFileStream(
        source,
        cancelToken: CancelToken(),
        onProgress: progress.add,
      );
      await for (final chunk in tracked) {
        received.addAll(chunk);
      }
      expect(received, [1, 2, 3, 4, 5]);
      expect(progress, [3, 5]);
    });

    test('ends the stream right after cancel without new data events', () async {
      final controller = StreamController<List<int>>();
      final tokenSource = CancelTokenSource();
      final progress = <int>[];
      final tracked = trackFileStream(
        controller.stream,
        cancelToken: tokenSource.token,
        onProgress: progress.add,
      );
      final received = <List<int>>[];
      final errors = <Object>[];
      final done = Completer<void>();
      tracked.listen(
        received.add,
        onError: errors.add,
        onDone: () {
          if (!done.isCompleted) {
            done.complete();
          }
        },
      );
      controller.add([1, 1, 1]);
      await Future<void>.delayed(Duration.zero);

      tokenSource.cancel();
      await done.future;

      expect(received, [
        [1, 1, 1],
      ]);
      expect(errors.single, isA<FileTransferCanceledException>());
      expect(progress, [3]);
      await controller.close();
    });

    test('passes bytes through when progress is omitted', () async {
      final source = _byteStream([
        [1, 2],
        [3],
      ]);
      final received = <int>[];
      final tracked = trackFileStream(source, cancelToken: CancelToken());
      await for (final chunk in tracked) {
        received.addAll(chunk);
      }
      expect(received, [1, 2, 3]);
    });
  });

  group('openSendSourceStream', () {
    test('reads local file as byte stream', () async {
      final path = await _createTempFile('a.bin', [7, 8, 9]);
      final stream = await openSendSourceStream(path, isUri: false);
      final bytes = <int>[];
      await for (final chunk in stream) {
        bytes.addAll(chunk);
      }
      expect(bytes, [7, 8, 9]);
    });
  });

  group('calcFileMd5', () {
    test('流式计算本地文件 MD5', () async {
      final path = await _createTempFile('a.bin', [7, 8, 9]);

      final digest = await calcFileMd5(path, isUri: false, cancelToken: CancelToken());
      expect(digest, md5.convert([7, 8, 9]).toString());
    });

    test('空文件的摘要为 MD5 空值', () async {
      final path = await _createTempFile('empty.bin', <int>[]);

      final digest = await calcFileMd5(path, isUri: false, cancelToken: CancelToken());
      expect(digest, md5.convert(<int>[]).toString());
    });

    test('令牌已取消时抛出取消异常', () async {
      final path = await _createTempFile('a.bin', [7, 8, 9]);
      final tokenSource = CancelTokenSource();
      tokenSource.cancel();

      await expectLater(
        calcFileMd5(path, isUri: false, cancelToken: tokenSource.token),
        throwsA(isA<FileTransferCanceledException>()),
      );
    });
  });
}
