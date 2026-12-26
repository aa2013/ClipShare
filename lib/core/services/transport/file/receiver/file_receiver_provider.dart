import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:clipshare/core/constants/platform_constants.dart';
import 'package:clipshare/core/database/app_database.dart';
import 'package:clipshare/core/database/tables/device.dart';
import 'package:clipshare/core/extensions/file_extension.dart';
import 'package:clipshare/core/platform/channels/android/android_channel_provider.dart';
import 'package:clipshare/core/services/device/device_provider.dart';
import 'package:clipshare/core/services/device/local_device_info.dart';
import 'package:clipshare/core/services/device/local_device_info_provider.dart';
import 'package:clipshare/core/services/history/history_recorder_provider.dart';
import 'package:clipshare/core/services/notify/notification_payload.dart';
import 'package:clipshare/core/services/notify/notify_provider.dart';
import 'package:clipshare/core/services/transport/client/storage/storage_client.dart';
import 'package:clipshare/core/services/transport/file/file_transfer_provider.dart';
import 'package:clipshare/core/services/transport/file/models/protocol/forward_receiver_ready_msg.dart';
import 'package:clipshare/core/services/transport/file/models/protocol/storage_file_info.dart';
import 'package:clipshare/core/services/transport/file/sender/file_send_channel.dart';
import 'package:clipshare/core/settings/app_paths/app_paths_provider.dart';
import 'package:clipshare/core/settings/notification/notification_settings.dart';
import 'package:clipshare/core/settings/notification/notification_settings_provider.dart';
import 'package:clipshare/l10n/l10n.dart';
import 'package:clipshare/shared/enums/history_content_type.dart';
import 'package:clipshare/shared/extensions/string_extension.dart';
import 'package:clipshare/shared/utils/file_util.dart';
import 'package:clipshare/shared/utils/log.dart';
import 'package:clipshare/shared/utils/parallerl_task.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'file_receiver_provider.g.dart';

/// 接收完成通知的 key 前缀，点击通知后打开对应文件
const _receivedFileNotifyKeyPrefix = 'receive-file';

/// 进行中的接收会话：持有文件流写句柄与取消入口，终止时由 [FileReceiverNotifier.abortTask] 中断清理
class _ReceiveSession {
  final Socket? socket;
  final IOSink? sink;
  final String localPath;

  /// 取消入口：存储中转下载把它交给存储客户端，直连接收靠 socket 断开
  final CancelTokenSource cancelSource = CancelTokenSource();

  /// 终止标记，文件流侧轮询到该标记后停止处理
  bool canceled = false;

  _ReceiveSession({
    this.socket,
    this.sink,
    required this.localPath,
  });
}

/// 文件接收器：统一处理直连、中转、存储中转三条通道的接收落盘、
/// 进度上报与完成收尾（历史记录、系统通知、媒体库扫描）。
@Riverpod(keepAlive: true)
class FileReceiverNotifier extends _$FileReceiverNotifier {
  static const tag = 'FileReceiverNotifier';

  /// 进行中的接收会话，taskId -> session
  final _activeReceives = <String, _ReceiveSession>{};

  FileTransferNotifier get _board => ref.read(fileTransferProvider.notifier);

  DeviceState get _deviceState => ref.read(deviceProvider).requireValue;

  LocalDeviceInfo get _localDeviceInfo => ref.read(localDeviceInfoProvider).requireValue;

  HistoryRecorderNotifier get _historyRecorder => ref.read(historyRecorderProvider.notifier);

  NotifyNotifier get _notify => ref.read(notifyProvider.notifier);

  NotificationSettings get _notificationSettings => ref.read(notificationSettingsProvider).requireValue;

  AndroidChannelNotifier get _androidChannel => ref.read(androidChannelProvider.notifier);

  @override
  void build() {}

  //region 三条通道的接收入口

  /// 直连接收：反连发送端临时端口拉取文件流
  Future<void> receiveDirect({
    required String ip,
    required int port,
    required int size,
    required String fileName,
    required String devId,
    required int fileId,
    String? md5,
  }) async {
    final socket = await Socket.connect(ip, port);
    await _receiveSocket(
      socket,
      fileName: fileName,
      totalSize: size,
      devId: devId,
      fileId: fileId,
      md5: md5,
    );
  }

  /// 中转接收：连上中转服务器并告知发送端就绪后拉取文件流
  Future<void> receiveForward({
    required String host,
    required int port,
    required int size,
    required String fileName,
    required String devId,
    required int fileId,
    required String targetDevId,
    String? md5,
  }) async {
    final socket = await Socket.connect(host, port);
    final ready = ForwardReceiverReadyMsg(
      targetDevId: targetDevId,
      fileId: fileId,
      selfDevId: _localDeviceInfo.baseDeviceInfo.guid,
    );
    socket.add(ready.encodePacket());
    await _receiveSocket(
      socket,
      fileName: fileName,
      totalSize: size,
      devId: devId,
      fileId: fileId,
      md5: md5,
    );
  }

  /// 存储中转接收：从云端下载文件后走统一收尾，成功后清理云端文件
  Future<void> receiveFromStorage({
    required StorageClient client,
    required String datePath,
    required String fromDevId,
    required int fileId,
  }) async {
    final infoPath = '$datePath/files/$fileId';
    final infoBytes = await client.readFileBytes(infoPath);
    if (infoBytes == null) {
      logger.warn(tag, 'storage file info not found. path=$infoPath');
      return;
    }
    final info = StorageFileInfo.fromJson(jsonDecode(utf8.decode(infoBytes)));
    final storageFilePath = '$datePath/files/${info.fileName}';
    final localPath = await _resolveLocalPath(info.fileName);
    final taskId = _registerTask(
      fileName: info.fileName,
      localPath: localPath,
      totalSize: info.size,
      devId: fromDevId,
      fileId: fileId,
    );
    final session = _ReceiveSession(localPath: localPath);
    _activeReceives[taskId] = session;
    var completed = false;
    try {
      final downloaded = await client.downloadFile(
        storageFilePath,
        localPath,
        cancelToken: session.cancelSource.token,
        onProgress: (count, total) {
          if (session.canceled) {
            return;
          }
          _board.updateReceiveProgress(taskId, count);
        },
      );
      if (!downloaded) {
        throw Exception('download storage file failed: $storageFilePath');
      }
      await _verifyMd5(session, taskId, localPath, info.md5);
      if (session.canceled) {
        return;
      }
      completed = true;
      // 校验通过后才清理云端文件，文件损坏时保留云端副本
      await _removeStorageFile(client, infoPath);
      await _removeStorageFile(client, storageFilePath);
      await _completeReceive(
        taskId: taskId,
        fileId: fileId,
        devId: fromDevId,
        localPath: localPath,
        totalSize: info.size,
      );
    } catch (err, stack) {
      if (!session.canceled) {
        _failReceive(taskId, err);
        logger.error(tag, 'receive storage file failed. file=${info.fileName}, err=$err', stack);
      }
    } finally {
      _activeReceives.remove(taskId);
      if (!completed) {
        await _discardPartialFile(localPath);
      }
    }
  }

  //endregion

  /// 终止接收任务：中断文件流或存储下载并标记取消。
  /// 半成品文件由接收流程的收尾逻辑删除，避免与仍在写入的下载产生竞态。
  Future<void> abortTask(String taskId) async {
    final session = _activeReceives.remove(taskId);
    if (session == null) {
      return;
    }
    session.canceled = true;
    session.socket?.destroy();
    session.cancelSource.cancel();
    _board.cancelReceiveTask(taskId);
  }

  //region socket 流接收

  /// 从 socket 接收文件流并落盘，仅在字节数匹配、摘要校验通过且写入完成后走成功收尾
  Future<void> _receiveSocket(
    Socket socket, {
    required String fileName,
    required int totalSize,
    required String devId,
    required int fileId,
    String? md5,
  }) async {
    final startTime = DateTime.now();
    final localPath = await _resolveLocalPath(fileName);
    final taskId = _registerTask(
      fileName: fileName,
      localPath: localPath,
      totalSize: totalSize,
      devId: devId,
      fileId: fileId,
    );
    final sink = File(localPath).openWrite();
    final session = _ReceiveSession(socket: socket, sink: sink, localPath: localPath);
    _activeReceives[taskId] = session;
    var transferred = 0;
    var completed = false;
    try {
      // 经转换器统计字节进度后写入文件，addStream 自带背压避免数据积压内存
      final tracked = socket.cast<List<int>>().transform(
        StreamTransformer<List<int>, List<int>>.fromHandlers(
          handleData: (data, out) {
            if (session.canceled) {
              out.addError(const FileTransferCanceledException());
              out.close();
              return;
            }
            transferred += data.length;
            _board.updateReceiveProgress(taskId, transferred);
            out.add(data);
          },
        ),
      );
      await sink.addStream(tracked);
      if (session.canceled) {
        return;
      }
      // 流结束不代表文件已收完整
      if (transferred != totalSize) {
        throw FileSystemException('received file size mismatch: expected=$totalSize, actual=$transferred', localPath);
      }
      await sink.flush();
      if (session.canceled) {
        return;
      }
      // 读回校验前先关闭落盘句柄；IOSink 重复 close 为幂等操作，finally 中仍会关闭
      await sink.close();
      await _verifyMd5(session, taskId, localPath, md5);
      if (session.canceled) {
        return;
      }
      completed = true;
      await _completeReceive(
        taskId: taskId,
        fileId: fileId,
        devId: devId,
        localPath: localPath,
        totalSize: totalSize,
        startTime: startTime,
      );
    } catch (err, stack) {
      if (!session.canceled) {
        _failReceive(taskId, err);
        logger.error(tag, 'receive file failed. file=$fileName, err=$err', stack);
      }
    } finally {
      _activeReceives.remove(taskId);
      await sink.close();
      socket.destroy();
      if (!completed) {
        await _discardPartialFile(localPath);
      }
    }
  }

  //endregion

  //region 公共收尾

  /// 按失败原因收口接收任务：摘要不一致为文件损坏，其余为传输失败
  void _failReceive(String taskId, Object err) {
    if (err is FileMd5MismatchException) {
      _board.corruptReceiveTask(taskId);
    } else {
      _board.failReceiveTask(taskId);
    }
  }

  /// 校验落盘文件的 MD5：未携带摘要时跳过，仅此前的字节数校验生效；
  /// 携带时任务置为校验中，读回文件的摘要与 [md5] 不一致则抛出 [FileMd5MismatchException]
  Future<void> _verifyMd5(_ReceiveSession session, String taskId, String localPath, String? md5) async {
    if (md5 == null || md5.isEmpty) {
      return;
    }
    _board.markReceiveVerifying(taskId);
    final actual = await calcFileMd5(localPath, isUri: false, cancelToken: session.cancelSource.token);
    if (actual != md5) {
      throw FileMd5MismatchException(md5, actual);
    }
  }

  /// 登记接收任务到状态中枢
  String _registerTask({
    required String fileName,
    required String localPath,
    required int totalSize,
    required String devId,
    required int fileId,
  }) {
    final devName = _deviceState.getStoredName(devId) ?? unknownDeviceName;
    return _board.registerReceiveTask(
      devId: devId,
      devName: devName,
      fileName: fileName,
      localPath: localPath,
      totalSize: totalSize,
      fileId: fileId,
    );
  }

  /// 清洗协议文件名（保留目录结构）、逐级创建目录并对重名文件追加序号
  Future<String> _resolveLocalPath(String fileName) async {
    final appPaths = await ref.read(appPathsProvider.future);
    final safeName = FileUtil.sanitizeReceivedFileName(fileName);
    var file = File('${appPaths.fileStorePath}/$safeName'.normalizePath);
    await file.parent.create(recursive: true);
    while (await file.exists()) {
      file = File('${file.parent.path}/${file.buildDuplicateSeqName()}'.normalizePath);
    }
    return file.path;
  }

  /// 接收完成收尾：标记完成、写本地历史记录并广播刷新（不参与同步）、按配置发通知、Android 刷新媒体库
  Future<void> _completeReceive({
    required String taskId,
    required int fileId,
    required String devId,
    required String localPath,
    required int totalSize,
    DateTime? startTime,
  }) async {
    _board.completeReceiveTask(taskId);
    final history = History(
      id: fileId,
      uid: 0,
      time: (startTime ?? DateTime.now()).toString(),
      content: localPath,
      type: HistoryContentType.file.value,
      devId: devId,
      top: false,
      sync: false,
      size: totalSize,
    );
    try {
      await _historyRecorder.recordLocal(history);
    } catch (err, stack) {
      logger.error(tag, 'record received file history failed. file=$localPath, err=$err', stack);
    }
    if (_notificationSettings.notifyOnReceivedFile) {
      await _notify.notify(
        title: localPath.split(RegExp(r'[/\\]')).last,
        content: l10n.receivedFileNotifyContent,
        key: '$_receivedFileNotifyKeyPrefix-$fileId',
        payload: NotificationPayload(
          type: .openFile,
          data: {
            NotificationPayload.filePathKey: localPath,
          },
        ),
      );
    }
    if (isAndroid && File(localPath).isMediaFile) {
      _androidChannel.notifyMediaScan(localPath);
    }
  }

  /// 删除接收失败的半成品文件
  Future<void> _discardPartialFile(String localPath) async {
    try {
      final file = File(localPath);
      if (await file.exists()) {
        await file.delete();
      }
    } catch (err) {
      logger.warn(tag, 'delete partial file failed: $localPath, $err');
    }
  }

  /// 删除云端文件，失败仅告警不中断收尾
  Future<void> _removeStorageFile(StorageClient client, String path) async {
    if (!await client.deleteFile(path)) {
      logger.warn(tag, 'delete storage file failed. path=$path');
    }
  }

  //endregion
}
