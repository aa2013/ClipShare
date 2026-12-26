import 'dart:async';
import 'dart:io';

import 'package:clipshare/core/services/device/local_device_info.dart';
import 'package:clipshare/core/services/transport/file/models/file_transfer_task.dart';
import 'package:clipshare/shared/extensions/cancellable_extension.dart';
import 'package:clipshare/shared/utils/parallerl_task.dart';
import 'package:crypto/crypto.dart';
import 'package:uri_file_reader/uri_file_reader.dart';

/// 用户终止传输时由通道抛出，用于中断进行中的文件流
class FileTransferCanceledException implements Exception {
  const FileTransferCanceledException();

  @override
  String toString() => 'FileTransferCanceledException';
}

/// 落盘文件的 MD5 与发送端声明的摘要不一致时由接收流程抛出
class FileMd5MismatchException implements Exception {
  /// 发送端声明的摘要
  final String expected;

  /// 落盘文件实际算出的摘要
  final String actual;

  const FileMd5MismatchException(this.expected, this.actual);

  @override
  String toString() => 'FileMd5MismatchException(expected=$expected, actual=$actual)';
}

/// 收集流式摘要计算的最终结果
class _DigestCollector implements Sink<Digest> {
  Digest? _digest;

  @override
  void add(Digest data) {
    _digest = data;
  }

  @override
  void close() {}

  Digest get digest => _digest!;
}

/// 单文件发送入参
class FileSendJob {
  /// 目标设备（协议路由与消息发送使用）
  final BaseDeviceInfo device;

  /// 传输任务
  final FileTransferTask task;

  /// 取消令牌，通道在关键节点轮询；取消后中断传输并抛出 [FileTransferCanceledException]
  final CancelToken cancelToken;

  /// 字节进度回调，入参为累计已发送字节
  final void Function(int transferredBytes) onProgress;

  const FileSendJob({
    required this.device,
    required this.task,
    required this.cancelToken,
    required this.onProgress,
  });
}

/// 文件发送通道抽象：由具体传输协议实现单文件的流式发送
abstract class FileSendChannel {
  /// 发送单文件；失败或取消时抛出异常，任务状态由调度方统一收口
  Future<void> send(FileSendJob job);
}

/// 打开发送源文件流：content uri 经 uriFileReader 读取，本地文件直接按字节流打开
Future<Stream<List<int>>> openSendSourceStream(String localPath, {required bool isUri}) async {
  if (isUri) {
    final stream = await uriFileReader.readFileAsBytesStream(localPath);
    if (stream == null) {
      throw Exception('read uri file stream failed: $localPath');
    }
    return stream;
  }
  return File(localPath).openRead();
}

/// 流式计算文件 MD5（十六进制），[localPath] 与 [isUri] 含义同 [openSendSourceStream]。
/// 分块读取，不把整个文件载入内存；[cancelToken] 触发时抛出 [FileTransferCanceledException]。
Future<String> calcFileMd5(String localPath, {required bool isUri, required CancelToken cancelToken}) async {
  final collector = _DigestCollector();
  final digestSink = md5.startChunkedConversion(collector);
  final source = await openSendSourceStream(localPath, isUri: isUri);
  final tracked = trackFileStream(source, cancelToken: cancelToken);
  await for (final chunk in tracked) {
    digestSink.add(chunk);
  }
  digestSink.close();
  return collector.digest.toString();
}

/// 为文件流附加进度统计与取消支持。
///
/// 取消时立即结束输出流，下游（socket 写入、HTTP 上传）随之中断，
/// 不需要等待下一个数据块到达。[onProgress] 为空时只做取消支持。
Stream<List<int>> trackFileStream(
  Stream<List<int>> source, {
  required CancelToken cancelToken,
  void Function(int transferredBytes)? onProgress,
}) {
  final progress = onProgress;
  final Stream<List<int>> progressed;
  if (progress == null) {
    progressed = source;
  } else {
    var transferred = 0;
    progressed = source.transform(
      StreamTransformer<List<int>, List<int>>.fromHandlers(
        handleData: (data, sink) {
          transferred += data.length;
          progress(transferred);
          sink.add(data);
        },
      ),
    );
  }
  return progressed.cancellable(
    cancelToken,
    cancelError: () => const FileTransferCanceledException(),
  );
}
