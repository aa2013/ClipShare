import 'package:clipshare/core/services/transport/file/enums/file_transfer_state.dart';
import 'package:clipshare/core/services/transport/file/models/file_transfer_task.dart';
import 'package:clipshare/core/services/transport/file/models/protocol/direct_file_msg.dart';
import 'package:clipshare/core/services/transport/file/models/protocol/file_name_codec.dart';
import 'package:clipshare/core/services/transport/file/models/protocol/forward_receiver_ready_msg.dart';
import 'package:clipshare/core/services/transport/file/models/protocol/forward_send_file_msg.dart';
import 'package:clipshare/core/services/transport/file/models/protocol/storage_file_info.dart';
import 'package:clipshare/l10n/l10n.dart';
import 'package:clipshare/shared/enums/history_content_type.dart';
import 'package:clipshare/shared/utils/file_util.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  /// 构造发送任务，未指定的字段取固定值，仅用于验证派生逻辑
  FileTransferTask buildTask({
    String fileName = 'a.txt',
    String devName = 'dev',
    FileTransferState state = .pending,
    int transferredBytes = 0,
  }) {
    return FileTransferTask(
      id: 'task-1',
      direction: .send,
      devId: 'dev-1',
      devName: devName,
      fileName: fileName,
      localPath: '/tmp/$fileName',
      totalSize: 200,
      fileId: 1,
      groupKey: null,
      transferredBytes: transferredBytes,
      state: state,
    );
  }

  group('协议文件名编解码', () {
    test('无目录层级时原样拼接且无分组键', () {
      expect(buildProtocolFileName([], 'a.txt'), 'a.txt');
      expect(parseProtocolFileGroupKey('a.txt'), isNull);
    });

    test('多级目录以 / 拼接并提取顶层分组键', () {
      final name = buildProtocolFileName(['photos', 'sub'], 'a.png');
      expect(name, 'photos/sub/a.png');
      expect(parseProtocolFileGroupKey(name), 'photos');
    });
  });

  group('DirectFileMsg', () {
    test('toJson/fromJson 往返保持字段', () {
      const msg = DirectFileMsg(fileName: 'photos/a.png', size: 1024, port: 8080, fileId: 123);
      final restored = DirectFileMsg.fromJson(msg.toJson());
      expect(restored.fileName, msg.fileName);
      expect(restored.size, msg.size);
      expect(restored.port, msg.port);
      expect(restored.fileId, msg.fileId);
    });

    test('携带 md5 时往返保持，缺失时为 null 且不写入该键', () {
      const msg = DirectFileMsg(fileName: 'a.txt', size: 1024, port: 8080, fileId: 123, md5: 'd41d8cd98f00b204e9800998ecf8427e');
      final restored = DirectFileMsg.fromJson(msg.toJson());
      expect(restored.md5, msg.md5);

      //旧版本发送端的消息没有 md5 键
      final legacy = DirectFileMsg.fromJson({'fileName': 'a.txt', 'size': 1, 'port': 80, 'fileId': 1});
      expect(legacy.md5, isNull);
      expect(legacy.toJson(), isNot(contains('md5')));
    });
  });

  group('ForwardSendFileMsg', () {
    test('包含中转协议约定的字段与类型', () {
      const msg = ForwardSendFileMsg(
        fileName: 'a.txt',
        size: 10,
        fileId: 5,
        targetDevId: 'dev-2',
        selfDevId: 'dev-1',
      );
      final json = msg.toJson();
      expect(json['fileName'], 'a.txt');
      expect(json['size'], '10');
      expect(json['fileId'], '5');
      expect(json['target'], 'dev-2');
      expect(json['connType'], 'sendFile');
      expect(json['self'], 'dev-1');
      //中转服务器按字符串解析整条消息，未设置摘要时不写入该键
      expect(json, isNot(contains('md5')));
    });

    test('md5 以字符串携带', () {
      const msg = ForwardSendFileMsg(
        fileName: 'a.txt',
        size: 10,
        fileId: 5,
        targetDevId: 'dev-2',
        selfDevId: 'dev-1',
        md5: 'd41d8cd98f00b204e9800998ecf8427e',
      );
      expect(msg.toJson()['md5'], 'd41d8cd98f00b204e9800998ecf8427e');
    });
  });

  group('ForwardReceiverReadyMsg', () {
    test('wire 值为 recFile 且字段完整', () {
      const msg = ForwardReceiverReadyMsg(targetDevId: 'dev-1', fileId: 5, selfDevId: 'dev-2');
      final json = msg.toJson();
      expect(json['connType'], 'recFile');
      expect(json['target'], 'dev-1');
      expect(json['fileId'], '5');
      expect(json['self'], 'dev-2');
    });
  });

  group('StorageFileInfo', () {
    test('toJson/fromJson 往返保持字段', () {
      const info = StorageFileInfo(fileName: 'sub/a.txt', size: 8);
      final restored = StorageFileInfo.fromJson(info.toJson());
      expect(restored.fileName, info.fileName);
      expect(restored.size, info.size);
      expect(restored.md5, isNull);
    });

    test('携带 md5 时往返保持，旧版本信息文件缺失时为 null', () {
      const info = StorageFileInfo(fileName: 'sub/a.txt', size: 8, md5: 'd41d8cd98f00b204e9800998ecf8427e');
      expect(StorageFileInfo.fromJson(info.toJson()).md5, info.md5);

      final legacy = StorageFileInfo.fromJson({'fileName': 'sub/a.txt', 'size': 8});
      expect(legacy.md5, isNull);
      expect(legacy.toJson(), isNot(contains('md5')));
    });
  });

  group('FileTransferState', () {
    test('仅完成、取消、失败与损坏为已结束', () {
      final settled = FileTransferState.values.where((state) => state.settled).toSet();
      expect(settled, <FileTransferState>{.done, .canceled, .error, .corrupted});
    });

    test('失败收口包含传输失败与文件损坏', () {
      final failed = FileTransferState.values.where((state) => state.failed).toSet();
      expect(failed, <FileTransferState>{.error, .corrupted});
    });

    test('各固定状态映射到对应文案', () {
      expect(FileTransferState.pending.stateLabel, l10n.waitingTransfer);
      expect(FileTransferState.hashing.stateLabel, l10n.transferCalculating);
      expect(FileTransferState.verifying.stateLabel, l10n.transferVerifying);
      expect(FileTransferState.canceled.stateLabel, l10n.transferCanceled);
      expect(FileTransferState.error.stateLabel, l10n.failed);
      expect(FileTransferState.corrupted.stateLabel, l10n.transferCorrupted);
    });

    test('传输中与已完成没有固定文案，由调用方展示速度或完成态', () {
      expect(FileTransferState.transferring.stateLabel, isNull);
      expect(FileTransferState.done.stateLabel, isNull);
    });

    test('排序权重按展示顺序递增', () {
      const ordered = <FileTransferState>[.transferring, .hashing, .verifying, .pending, .error, .corrupted, .canceled, .done];
      final weights = [for (final state in ordered) state.sortWeight];
      expect(weights, [...weights]..sort());
    });
  });

  group('FileTransferTask', () {
    test('progress 按已传输字节计算并收敛到 0~1', () {
      expect(buildTask(transferredBytes: 0).progress, 0);
      expect(buildTask(transferredBytes: 100).progress, 0.5);
      expect(buildTask(transferredBytes: 300).progress, 1);
    });

    test('仅未结束的任务可终止', () {
      expect(buildTask(state: .pending).cancellable, isTrue);
      expect(buildTask(state: .hashing).cancellable, isTrue);
      expect(buildTask(state: .transferring).cancellable, isTrue);
      expect(buildTask(state: .verifying).cancellable, isTrue);
      expect(buildTask(state: .done).cancellable, isFalse);
      expect(buildTask(state: .canceled).cancellable, isFalse);
      expect(buildTask(state: .error).cancellable, isFalse);
      expect(buildTask(state: .corrupted).cancellable, isFalse);
    });

    test('展示名只取协议文件名末段', () {
      expect(buildTask(fileName: 'photos/sub/a.png').displayName, 'a.png');
      expect(buildTask(fileName: 'a.txt').displayName, 'a.txt');
    });

    test('排序先按状态权重，同状态按设备名', () {
      final tasks = [
        buildTask(state: .done, devName: 'a'),
        buildTask(state: .error, devName: 'z'),
        buildTask(state: .pending, devName: 'z'),
        buildTask(state: .pending, devName: 'a'),
        buildTask(state: .transferring, devName: 'a'),
      ];
      final sorted = [...tasks]..sort();
      expect(sorted.map((task) => '${task.state.name}-${task.devName}'), [
        'transferring-a',
        'pending-a',
        'pending-z',
        'error-z',
        'done-a',
      ]);
    });
  });

  group('接收文件名处理', () {
    test('sanitize 保留目录结构并消除路径穿越片段', () {
      final sanitized = FileUtil.sanitizeReceivedFileName('photos/../a.png');
      //按平台路径分隔符拆分
      final parts = sanitized.split(RegExp(r'[/\\]'));
      //包含目录层级且不含穿越片段
      expect(parts.contains('..'), isFalse);
      expect(parts.contains('photos'), isTrue);
      expect(parts.last, 'a.png');
    });

    test('HistoryContentType.file 的值为 File', () {
      expect(HistoryContentType.file.value, 'File');
    });
  });
}
