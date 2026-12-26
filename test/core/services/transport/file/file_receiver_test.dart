import 'dart:convert';
import 'dart:io';

import 'package:clipshare/core/database/app_database.dart';
import 'package:clipshare/core/database/app_database_provider.dart';
import 'package:clipshare/core/database/tables/device.dart';
import 'package:clipshare/core/services/device/device_provider.dart';
import 'package:clipshare/core/services/device/device_registry.dart';
import 'package:clipshare/core/services/history/history_event.dart';
import 'package:clipshare/core/services/history/history_recorder_provider.dart';
import 'package:clipshare/core/services/transport/client/storage/storage_client.dart';
import 'package:clipshare/core/services/transport/file/enums/file_transfer_state.dart';
import 'package:clipshare/core/services/transport/file/file_transfer_provider.dart';
import 'package:clipshare/core/services/transport/file/models/file_transfer_task.dart';
import 'package:clipshare/core/services/transport/file/models/protocol/storage_file_info.dart';
import 'package:clipshare/core/services/transport/file/receiver/file_receiver_provider.dart';
import 'package:clipshare/core/settings/app_paths/app_paths.dart';
import 'package:clipshare/core/settings/app_paths/app_paths_provider.dart';
import 'package:clipshare/core/settings/clipboard/clipboard_settings.dart';
import 'package:clipshare/core/settings/clipboard/clipboard_settings_provider.dart';
import 'package:clipshare/core/settings/notification/notification_settings.dart';
import 'package:clipshare/core/settings/notification/notification_settings_provider.dart';
import 'package:clipshare/shared/utils/parallerl_task.dart';
import 'package:crypto/crypto.dart';
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

/// 提供空设备表，接收任务使用未知设备名称。
class _TestDeviceNotifier extends DeviceNotifier {
  @override
  Future<DeviceState> build() async => DeviceState(
        storedDevices: const {},
        discoveryDevices: const {},
        registry: DeviceRegistry(),
        self: unknownDevice(),
        selfId: 'self',
      );
}

/// 收集接收成功事件，隔离历史事件的后续同步处理。
class _TestHistoryRecorder extends HistoryRecorderNotifier {
  final received = <HistoryDeltaEvent>[];

  @override
  Future<void> build() async {}

  /// 记录 [event]，用于验证失败传输不会广播成功历史。
  @override
  void emitDelta(HistoryDeltaEvent event) {
    received.add(event);
  }
}

/// 假存储客户端：只实现接收路径用到的方法，信息文件按发送端的信息对象序列化
class _FakeStorageClient implements StorageClient {
  _FakeStorageClient({required this.info, required this.content});

  final StorageFileInfo info;
  final List<int> content;
  final deletedPaths = <String>[];

  @override
  Future<List<int>?> readFileBytes(String path, {StorageProgressFunc? onProgress}) async {
    return utf8.encode(jsonEncode(info.toJson()));
  }

  @override
  Future<bool> downloadFile(
    String path,
    String localPath, {
    StorageProgressFunc? onProgress,
    bool isLocalDir = false,
    CancelToken? cancelToken,
  }) async {
    await File(localPath).writeAsBytes(content, flush: true);
    onProgress?.call(content.length, content.length);
    return true;
  }

  @override
  Future<bool> deleteFile(String path) async {
    deletedPaths.add(path);
    return true;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) {
    throw UnimplementedError('${invocation.memberName} is not faked');
  }
}

/// 一次存储中转接收的结果快照
typedef _StorageReceiveResult = ({FileTransferTask task, File file, _FakeStorageClient client});

/// 使用真实本地 socket 验证提前断流、内容损坏与完整接收的落盘、任务及历史结果。
void main() {
  const fileName = 'received.bin';
  const fileId = 123;
  const payload = [1, 2, 3, 4];
  /// 与 [payload] 等长但内容不同，字节数校验无法识别，只能由摘要拦截
  const corruptedPayload = [1, 2, 3, 5];
  const stateSyncWait = Duration(milliseconds: 250);
  const storageDatePath = 'history/sender/2026-12-26';
  final payloadMd5 = md5.convert(payload).toString();
  late Directory tempDir;
  late AppDatabase db;
  late ProviderContainer container;
  late _TestHistoryRecorder recorder;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('clipshare-receiver-');
    db = AppDatabase(NativeDatabase.memory());
    recorder = _TestHistoryRecorder();
    container = ProviderContainer(overrides: [
      appDbProvider.overrideWith((ref) async => db),
      deviceProvider.overrideWith(_TestDeviceNotifier.new),
      historyRecorderProvider.overrideWith(() => recorder),
      clipboardSettingsProvider.overrideWith((ref) async => const ClipboardSettings()),
      notificationSettingsProvider.overrideWith((ref) async => const NotificationSettings()),
      appPathsProvider.overrideWith((ref) async => AppPaths(
            rootStorePath: tempDir.path,
            imageStorePath: tempDir.path,
            databasePath: tempDir.path,
            androidPrivateDocumentPath: tempDir.path,
            androidPrivatePicturesPath: tempDir.path,
            documentsPath: tempDir.path,
            luaLibDirPath: tempDir.path,
            cachePath: tempDir.path,
            logsDirPath: tempDir.path,
            updateDownloadFileDirPath: tempDir.path,
          )),
    ]);
    await container.read(appDbProvider.future);
    await container.read(deviceProvider.future);
    await container.read(clipboardSettingsProvider.future);
    await container.read(notificationSettingsProvider.future);
    await container.read(historyRecorderProvider.future);
  });

  tearDown(() async {
    container.dispose();
    await db.close();
    await tempDir.delete(recursive: true);
  });

  for (final scenario in [
    (name: '发送端中途关闭连接', bytes: payload, size: payload.length + 1, md5: null, expected: FileTransferState.error),
    (name: '发送端未发送数据即关闭连接', bytes: <int>[], size: payload.length, md5: null, expected: FileTransferState.error),
    (name: '实际数据超过声明大小', bytes: payload, size: payload.length - 1, md5: null, expected: FileTransferState.error),
    (name: '完整文件', bytes: payload, size: payload.length, md5: null, expected: FileTransferState.done),
    (name: '空文件', bytes: <int>[], size: 0, md5: null, expected: FileTransferState.done),
    (name: '摘要一致', bytes: payload, size: payload.length, md5: payloadMd5, expected: FileTransferState.done),
    (name: '空文件摘要一致', bytes: <int>[], size: 0, md5: md5.convert(<int>[]).toString(), expected: FileTransferState.done),
    (name: '字节数一致但内容与摘要不符', bytes: corruptedPayload, size: corruptedPayload.length, md5: payloadMd5, expected: FileTransferState.corrupted),
    (name: '摘要为空时只校验字节数', bytes: payload, size: payload.length, md5: '', expected: FileTransferState.done),
  ]) {
    test(scenario.name, () async {
      final server = await ServerSocket.bind(InternetAddress.loopbackIPv4, 0);
      Socket? sender;
      final subscription = server.listen((socket) async {
        sender = socket;
        socket.add(scenario.bytes);
        await socket.flush();
        await socket.close();
      });
      addTearDown(() async {
        sender?.destroy();
        await subscription.cancel();
        await server.close();
      });

      final receiver = container.read(fileReceiverProvider.notifier);
      await receiver.receiveDirect(
        ip: InternetAddress.loopbackIPv4.address,
        port: server.port,
        size: scenario.size,
        fileName: fileName,
        devId: 'sender',
        fileId: fileId,
        md5: scenario.md5,
      );
      await Future<void>.delayed(stateSyncWait);

      final tasks = container.read(fileTransferProvider);
      final file = File('${tempDir.path}/files/$fileName');
      final histories = await db.select(db.histories).get();
      expect(tasks, hasLength(1));
      expect(tasks.single.transferredBytes, scenario.bytes.length);
      if (scenario.expected != FileTransferState.done) {
        expect(tasks.single.state, scenario.expected);
        expect(await file.exists(), isFalse);
        expect(histories, isEmpty);
        expect(recorder.received, isEmpty);
        return;
      }
      expect(tasks.single.state, FileTransferState.done);
      expect(await file.readAsBytes(), scenario.bytes);
      expect(histories, hasLength(1));
      expect(histories.single.sync, isFalse);
      expect(recorder.received, hasLength(1));
      expect(recorder.received.single.fromSync, isFalse);
      expect(recorder.received.single.history.sync, isFalse);
      final opRecords = await db.select(db.operationRecords).get();
      expect(opRecords, isEmpty);
    });
  }

  group('存储中转接收', () {
    /// 以给定云端内容与信息文件执行一次接收
    Future<_StorageReceiveResult> receive(List<int> content, StorageFileInfo info) async {
      final client = _FakeStorageClient(info: info, content: content);
      final receiver = container.read(fileReceiverProvider.notifier);
      await receiver.receiveFromStorage(client: client, datePath: storageDatePath, fromDevId: 'sender', fileId: fileId);
      await Future<void>.delayed(stateSyncWait);
      return (
        task: container.read(fileTransferProvider).single,
        file: File('${tempDir.path}/files/$fileName'),
        client: client,
      );
    }

    /// 断言文件损坏收口：本地文件已删除且未产生历史
    Future<void> expectDiscarded(FileTransferTask task, File file) async {
      expect(task.state, FileTransferState.corrupted);
      expect(await file.exists(), isFalse);
      expect(await db.select(db.histories).get(), isEmpty);
    }

    test('摘要一致：任务完成，本地文件保留，云端文件已清理', () async {
      final result = await receive(payload, StorageFileInfo(fileName: fileName, size: payload.length, md5: payloadMd5));

      expect(result.task.state, FileTransferState.done);
      expect(await result.file.readAsBytes(), payload);
      expect(result.client.deletedPaths, ['$storageDatePath/files/$fileId', '$storageDatePath/files/$fileName']);
      expect(await db.select(db.histories).get(), hasLength(1));
    });

    test('摘要不一致：任务标记文件损坏，本地文件删除，云端文件保留', () async {
      final result = await receive(corruptedPayload, StorageFileInfo(fileName: fileName, size: corruptedPayload.length, md5: payloadMd5));

      expect(result.client.deletedPaths, isEmpty);
      await expectDiscarded(result.task, result.file);
    });

    test('信息文件不含摘要（旧版本发送端）：只校验字节数', () async {
      final result = await receive(corruptedPayload, StorageFileInfo(fileName: fileName, size: corruptedPayload.length));

      expect(result.task.state, FileTransferState.done);
      expect(await result.file.readAsBytes(), corruptedPayload);
    });
  });
}
