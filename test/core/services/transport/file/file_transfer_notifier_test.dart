import 'dart:async';
import 'dart:io';

import 'package:clipshare/core/database/app_database.dart';
import 'package:clipshare/core/database/app_database_provider.dart';
import 'package:clipshare/core/database/tables/device.dart';
import 'package:clipshare/core/services/device/device_provider.dart';
import 'package:clipshare/core/services/device/device_registry.dart';
import 'package:clipshare/core/services/device/local_device_info.dart';
import 'package:clipshare/core/services/device/local_device_info_provider.dart';
import 'package:clipshare/core/services/history/history_event.dart';
import 'package:clipshare/core/services/history/history_recorder_provider.dart';
import 'package:clipshare/core/services/transport/file/enums/file_transfer_direction.dart';
import 'package:clipshare/core/services/transport/file/enums/file_transfer_state.dart';
import 'package:clipshare/core/services/transport/file/file_transfer_provider.dart';
import 'package:clipshare/core/services/transport/file/models/pending_transfer_file.dart';
import 'package:clipshare/core/services/transport/file/sender/direct_socket_send_channel.dart';
import 'package:clipshare/core/services/transport/file/sender/file_send_channel.dart';
import 'package:clipshare/core/services/transport/file/sender/forward_send_channel.dart';
import 'package:clipshare/core/services/transport/message_sync/sync_push_provider.dart';
import 'package:clipshare/core/settings/clipboard/clipboard_settings.dart';
import 'package:clipshare/core/settings/clipboard/clipboard_settings_provider.dart';
import 'package:clipshare/shared/enums/history_content_type.dart';
import 'package:clipshare/shared/enums/transport_protocol.dart';
import 'package:clipshare/shared/extensions/platform_extension.dart';
import 'package:clipshare/shared/models/app/version.dart';
import 'package:crypto/crypto.dart';
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../../helpers/history_notifier_fakes.dart';

/// 可控收口的假直连通道：send 记录入参并挂起，由测试按索引释放
class _FakeDirectChannel extends DirectSocketSendChannel {
  final sent = <FileSendJob>[];
  final _releaseCompleters = <Completer<void>>[];

  @override
  void build() {}

  @override
  Future<void> send(FileSendJob job) async {
    sent.add(job);
    job.onProgress(job.task.totalSize);
    final completer = Completer<void>();
    _releaseCompleters.add(completer);
    await completer.future;
    if (job.cancelToken.isCanceled) {
      throw const FileTransferCanceledException();
    }
  }

  /// 释放第 [index] 个挂起的发送任务
  void releaseAt(int index) {
    _releaseCompleters[index].complete();
  }
}

/// 假中转通道：直连协议设备不应触达，触达即测试失败
class _FakeForwardChannel extends ForwardSendChannel {
  @override
  void build() {}

  @override
  Future<void> send(FileSendJob job) {
    fail('forward channel should not be used for direct devices');
  }
}

class _FakeDeviceNotifier extends DeviceNotifier {
  final DeviceState _state;

  _FakeDeviceNotifier(this._state);

  @override
  Future<DeviceState> build() async => _state;
}

Device _device(String guid, {String? customName}) => emptyDevice(
      guid: guid,
      devName: 'name-$guid',
      customName: customName,
      type: 'Windows',
      isPaired: true,
    );

void main() {
  /// 夹具源文件大小，与任务声明的大小一致
  const sourceSize = 100;
  late AppDatabase db;
  late Directory tempDir;
  late _FakeDirectChannel directChannel;
  late DeviceRegistry registry;
  late ProviderContainer container;
  late FakeSyncPushNotifier syncPush;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('clipshare-send-');
    db = AppDatabase(NativeDatabase.memory());
    directChannel = _FakeDirectChannel();
    syncPush = FakeSyncPushNotifier();
    registry = DeviceRegistry();
    final container_ = ProviderContainer(
      overrides: [
        appDbProvider.overrideWith((ref) async => db),
        localDeviceInfoProvider.overrideWith(
          (ref) async => LocalDeviceInfo(
            baseDeviceInfo: BaseDeviceInfo(guid: 'self', name: 'self', type: PlatformType('Windows')),
            appVersion: const AppVersion('1.0.0', '100'),
            androidOsVersion: 0,
            localName: 'self',
            self: unknownDevice(),
          ),
        ),
        deviceProvider.overrideWith(
          () => _FakeDeviceNotifier(
            DeviceState(
              storedDevices: {
                'dev-1': _device('dev-1', customName: 'custom-dev-1'),
                'dev-2': _device('dev-2'),
              },
              discoveryDevices: const {},
              registry: registry,
              self: _device('self'),
              selfId: 'self',
            ),
          ),
        ),
        directSocketSendChannelProvider.overrideWith(() => directChannel),
        forwardSendChannelProvider.overrideWith(_FakeForwardChannel.new),
        clipboardSettingsProvider.overrideWith((ref) async => const ClipboardSettings()),
        syncPushProvider.overrideWith(() => syncPush),
      ],
    );
    container = container_;
    //预热异步 provider，避免 requireValue 命中加载态
    await container.read(appDbProvider.future);
    await container.read(localDeviceInfoProvider.future);
    await container.read(deviceProvider.future);
    await container.read(clipboardSettingsProvider.future);
    await container.read(historyRecorderProvider.future);
  });

  tearDown(() async {
    container.dispose();
    await db.close();
    await tempDir.delete(recursive: true);
  });

  /// 等待异步调度链传播
  Future<void> settle() async {
    await container.read(deviceProvider.future);
    await Future<void>.delayed(const Duration(milliseconds: 250));
  }

  /// 等到通道收到 [count] 个发送任务后再等待调度链传播。
  /// 派发通道前要异步读取源文件计算摘要，固定延时在机器负载高时可能赶不上
  Future<void> settleUntilSent(int count) async {
    final deadline = DateTime.now().add(const Duration(seconds: 5));
    while (directChannel.sent.length < count) {
      if (DateTime.now().isAfter(deadline)) {
        fail('timeout waiting for $count sent jobs, got ${directChannel.sent.length}');
      }
      await Future<void>.delayed(const Duration(milliseconds: 20));
    }
    await settle();
  }

  /// 生成 [sourceSize] 字节的真实源文件；发送前要读取文件计算摘要，假路径会导致任务失败
  PendingTransferFile pending(String name, {List<String> dirs = const []}) {
    final file = File('${tempDir.path}/$name');
    file.writeAsBytesSync(List.filled(sourceSize, 1));
    return PendingTransferFile(
      filePath: file.path,
      fileName: name,
      size: sourceSize,
      relativeDirs: dirs,
    );
  }

  test('入队即创建任务并携带协议文件名与分组键', () async {
    final baseDev = BaseDeviceInfo.fromDevice(_device('dev-1'));
    registry.addDevice(baseDev, TransportProtocol.direct, const AppVersion('1.0.0', '100'), const AppVersion('1.0.0', '100'));
    await container.read(fileTransferProvider.notifier).sendFiles(baseDev, [
      pending('a.png', dirs: ['photos']),
      pending('b.png'),
    ]);
    await settleUntilSent(1);

    final tasks = container.read(fileTransferProvider);
    expect(tasks.length, 2);
    final grouped = tasks.firstWhere((task) => task.fileName == 'photos/a.png');
    expect(grouped.groupKey, 'photos');
    expect(grouped.direction, FileTransferDirection.send);
    expect(grouped.devId, 'dev-1');
    expect(grouped.fileId, isNot(0));
    expect(tasks.any((task) => task.fileName == 'b.png' && task.groupKey == null), isTrue);
  });

  test('同一设备的发送严格串行，完成后自动推进下一个', () async {
    final baseDev = BaseDeviceInfo.fromDevice(_device('dev-1'));
    registry.addDevice(baseDev, TransportProtocol.direct, const AppVersion('1.0.0', '100'), const AppVersion('1.0.0', '100'));
    await container.read(fileTransferProvider.notifier).sendFiles(baseDev, [
      pending('a.txt'),
      pending('b.txt'),
    ]);
    await settleUntilSent(1);

    //第一个任务开始传输，第二个仍在排队
    expect(directChannel.sent.length, 1);
    var tasks = container.read(fileTransferProvider);
    expect(tasks.firstWhere((task) => task.fileName == 'a.txt').state, FileTransferState.transferring);
    expect(tasks.firstWhere((task) => task.fileName == 'b.txt').state, FileTransferState.pending);

    //释放第一个任务后第二个自动开始，完成任务先保留完成态展示
    directChannel.releaseAt(0);
    await settleUntilSent(2);
    expect(directChannel.sent.length, 2);
    tasks = container.read(fileTransferProvider);
    expect(tasks.firstWhere((task) => task.fileName == 'a.txt').state, FileTransferState.done);
    expect(tasks.firstWhere((task) => task.fileName == 'b.txt').state, FileTransferState.transferring);

    //完成任务展示保持时长后从任务表移除
    await Future<void>.delayed(const Duration(seconds: 1));
    await settle();
    tasks = container.read(fileTransferProvider);
    expect(tasks.any((task) => task.fileName == 'a.txt'), isFalse);
    expect(tasks.firstWhere((task) => task.fileName == 'b.txt').state, FileTransferState.transferring);
  });

  test('取消排队中的任务直接置为已取消，不影响进行中的任务', () async {
    final baseDev = BaseDeviceInfo.fromDevice(_device('dev-1'));
    registry.addDevice(baseDev, TransportProtocol.direct, const AppVersion('1.0.0', '100'), const AppVersion('1.0.0', '100'));
    final notifier = container.read(fileTransferProvider.notifier);
    await notifier.sendFiles(baseDev, [pending('a.txt'), pending('b.txt')]);
    await settleUntilSent(1);

    final pendingTask = container.read(fileTransferProvider).firstWhere((task) => task.fileName == 'b.txt');
    notifier.cancelTask(pendingTask.id);
    await settle();

    final tasks = container.read(fileTransferProvider);
    expect(tasks.firstWhere((task) => task.fileName == 'b.txt').state, FileTransferState.canceled);
    expect(tasks.firstWhere((task) => task.fileName == 'a.txt').state, FileTransferState.transferring);
  });

  test('取消传输中的任务经取消令牌中断后置为已取消', () async {
    final baseDev = BaseDeviceInfo.fromDevice(_device('dev-1'));
    registry.addDevice(baseDev, TransportProtocol.direct, const AppVersion('1.0.0', '100'), const AppVersion('1.0.0', '100'));
    final notifier = container.read(fileTransferProvider.notifier);
    await notifier.sendFiles(baseDev, [pending('a.txt')]);
    await settleUntilSent(1);

    final task = container.read(fileTransferProvider).firstWhere((task) => task.fileName == 'a.txt');
    notifier.cancelTask(task.id);
    directChannel.releaseAt(0);
    await settle();

    expect(container.read(fileTransferProvider).first.state, FileTransferState.canceled);
  });

  test('组级终止作用于同组全部任务', () async {
    final baseDev = BaseDeviceInfo.fromDevice(_device('dev-1'));
    registry.addDevice(baseDev, TransportProtocol.direct, const AppVersion('1.0.0', '100'), const AppVersion('1.0.0', '100'));
    final notifier = container.read(fileTransferProvider.notifier);
    await notifier.sendFiles(baseDev, [
      pending('a.png', dirs: ['photos']),
      pending('b.png', dirs: ['photos']),
    ]);
    await settleUntilSent(1);

    notifier.cancelGroup(.send, 'dev-1', 'photos');
    directChannel.releaseAt(0);
    await settle();

    final tasks = container.read(fileTransferProvider);
    expect(tasks.every((task) => task.state == .canceled || task.state == .done), isTrue);
    //第一个任务释放时取消令牌已生效，两个任务都不应处于传输中
    expect(tasks.every((task) => task.state != .transferring), isTrue);
  });

  test('不同设备并行发送，互不阻塞', () async {
    for (final guid in ['dev-1', 'dev-2']) {
      final baseDev = BaseDeviceInfo.fromDevice(_device(guid));
      registry.addDevice(baseDev, TransportProtocol.direct, const AppVersion('1.0.0', '100'), const AppVersion('1.0.0', '100'));
    }
    final notifier = container.read(fileTransferProvider.notifier);
    await notifier.sendFiles(BaseDeviceInfo.fromDevice(_device('dev-1')), [pending('a.txt')]);
    await notifier.sendFiles(BaseDeviceInfo.fromDevice(_device('dev-2')), [pending('b.txt')]);
    await settleUntilSent(2);

    //两个设备各有任务同时在传输
    expect(directChannel.sent.length, 2);
    final states = container.read(fileTransferProvider).map((task) => task.state).toSet();
    expect(states, {FileTransferState.transferring});
  });

  test('协议未知的设备不创建任务', () async {
    final baseDev = BaseDeviceInfo.fromDevice(_device('dev-x'));
    await container.read(fileTransferProvider.notifier).sendFiles(baseDev, [pending('a.txt')]);
    await settle();

    expect(container.read(fileTransferProvider), isEmpty);
    expect(directChannel.sent, isEmpty);
  });

  test('发送完成后仅写入本地历史且不生成同步操作记录', () async {
    final deltas = <HistoryDeltaEvent>[];
    final sub = container.read(historyRecorderProvider.notifier).events.listen(deltas.add);
    addTearDown(sub.cancel);

    final baseDev = BaseDeviceInfo.fromDevice(_device('dev-1'));
    registry.addDevice(baseDev, TransportProtocol.direct, const AppVersion('1.0.0', '100'), const AppVersion('1.0.0', '100'));
    await container.read(fileTransferProvider.notifier).sendFiles(baseDev, [pending('local.txt')]);
    await settleUntilSent(1);
    directChannel.releaseAt(0);
    await settle();

    final histories = await db.select(db.histories).get();
    expect(histories, hasLength(1));
    expect(histories.single.type, HistoryContentType.file.value);
    expect(histories.single.sync, isFalse);
    expect(deltas, hasLength(1));
    expect(deltas.single.fromSync, isFalse);
    expect(await db.select(db.operationRecords).get(), isEmpty);
    expect(syncPush.pushed, isEmpty);
  });

  test('清除仅移除已取消与失败的任务', () async {
    final baseDev = BaseDeviceInfo.fromDevice(_device('dev-1'));
    registry.addDevice(baseDev, TransportProtocol.direct, const AppVersion('1.0.0', '100'), const AppVersion('1.0.0', '100'));
    final notifier = container.read(fileTransferProvider.notifier);
    await notifier.sendFiles(baseDev, [pending('a.txt'), pending('b.txt')]);
    await settleUntilSent(1);

    notifier.clearFailed(.send);
    await settle();
    //全部仍在排队/传输中，无可清除项
    expect(container.read(fileTransferProvider).length, 2);

    final pendingTask = container.read(fileTransferProvider).firstWhere((task) => task.fileName == 'b.txt');
    notifier.cancelTask(pendingTask.id);
    notifier.clearFailed(.send);
    await settle();
    //已取消的 b 被清除，进行中的 a 保留
    final remaining = container.read(fileTransferProvider);
    expect(remaining.length, 1);
    expect(remaining.first.fileName, 'a.txt');
  });

  test('发送任务设备名优先使用存储设备的自定义名称', () async {
    final baseDev = BaseDeviceInfo.fromDevice(_device('dev-1'));
    expect(baseDev.name, 'name-dev-1');
    registry.addDevice(baseDev, TransportProtocol.direct, const AppVersion('1.0.0', '100'), const AppVersion('1.0.0', '100'));

    await container.read(fileTransferProvider.notifier).sendFiles(baseDev, [pending('a.txt')]);
    await settleUntilSent(1);

    final task = container.read(fileTransferProvider).single;
    expect(task.devName, 'custom-dev-1');
  });

  test('发送前计算源文件摘要并随任务交给通道', () async {
    final content = [1, 2, 3, 4];
    final file = File('${tempDir.path}/hashed.txt');
    file.writeAsBytesSync(content);
    final baseDev = BaseDeviceInfo.fromDevice(_device('dev-1'));
    registry.addDevice(baseDev, TransportProtocol.direct, const AppVersion('1.0.0', '100'), const AppVersion('1.0.0', '100'));
    await container.read(fileTransferProvider.notifier).sendFiles(baseDev, [
      PendingTransferFile(filePath: file.path, fileName: 'hashed.txt', size: content.length),
    ]);
    await settleUntilSent(1);

    final job = directChannel.sent.single;
    expect(job.task.md5, md5.convert(content).toString());
    expect(job.task.state, FileTransferState.transferring);
  });

  test('源文件不可读时任务失败且不触达通道', () async {
    final baseDev = BaseDeviceInfo.fromDevice(_device('dev-1'));
    registry.addDevice(baseDev, TransportProtocol.direct, const AppVersion('1.0.0', '100'), const AppVersion('1.0.0', '100'));
    await container.read(fileTransferProvider.notifier).sendFiles(baseDev, [
      PendingTransferFile(filePath: '${tempDir.path}/missing.txt', fileName: 'missing.txt', size: sourceSize),
    ]);
    await settle();

    expect(directChannel.sent, isEmpty);
    expect(container.read(fileTransferProvider).single.state, FileTransferState.error);
  });

  test('接收任务的校验中与损坏态收口，损坏任务按方向清除', () async {
    final notifier = container.read(fileTransferProvider.notifier);
    final taskId = notifier.registerReceiveTask(
      devId: 'dev-1',
      devName: 'dev-1',
      fileName: 'a.txt',
      localPath: '/tmp/a.txt',
      totalSize: sourceSize,
      fileId: 1,
    );
    notifier.markReceiveVerifying(taskId);
    await settle();
    expect(container.read(fileTransferProvider).single.state, FileTransferState.verifying);

    notifier.corruptReceiveTask(taskId);
    await settle();
    expect(container.read(fileTransferProvider).single.state, FileTransferState.corrupted);

    //损坏的是接收任务，清除发送方向不影响它
    notifier.clearFailed(.send);
    await settle();
    expect(container.read(fileTransferProvider).single.state, FileTransferState.corrupted);

    notifier.clearFailed(.receive);
    await settle();
    expect(container.read(fileTransferProvider), isEmpty);
  });
}
