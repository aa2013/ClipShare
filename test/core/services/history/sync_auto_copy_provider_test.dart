import 'dart:async';
import 'dart:io';

import 'package:clipshare/core/database/app_database.dart';
import 'package:clipshare/core/platform/channels/android/android_channel_provider.dart';
import 'package:clipshare/core/platform/channels/android/events/screen_opened_event.dart';
import 'package:clipshare/core/services/history/history_event.dart';
import 'package:clipshare/core/services/history/history_recorder_provider.dart';
import 'package:clipshare/core/services/history/sync_auto_copy_provider.dart';
import 'package:clipshare/core/settings/sync/sync_settings.dart';
import 'package:clipshare/core/settings/sync/sync_settings_provider.dart';
import 'package:clipshare/shared/enums/history_content_type.dart';
import 'package:clipshare/shared/models/history/op_method.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

/// 剪贴板监听插件通道名，测试拦截该通道的 copy 调用
const _clipboardChannelName = 'top.coclyun.clipshare/clipboard_listener';

/// 可控屏幕事件源的假 Android 通道：测试直接向流中投递屏幕事件
class _FakeAndroidChannelNotifier extends AndroidChannelNotifier {
  final events = StreamController<ScreenEvent>.broadcast();

  @override
  void build() {}

  @override
  Stream<ScreenEvent> get screenEvents => events.stream;
}

/// 假历史记录器：仅暴露 delta 流与 latest 缓存，测试直接推送事件
class _FakeHistoryRecorderNotifier extends HistoryRecorderNotifier {
  final deltaEvents = StreamController<HistoryDeltaEvent>.broadcast();

  History? fakeLatest;

  @override
  Future<void> build() async {}

  @override
  Stream<HistoryDeltaEvent> get events => deltaEvents.stream;

  @override
  History? get latest => fakeLatest;
}

/// 构造文本类型的历史记录
History _history(int id) {
  return History(
    id: id,
    uid: 0,
    time: '2026-12-03 00:00:00',
    content: 'content-$id',
    type: HistoryContentType.text.value,
    devId: 'dev',
    top: false,
    sync: true,
    size: 0,
  );
}

/// 构造同步落库的 add 事件
HistoryDeltaEvent _syncedAdd(int id) {
  return HistoryDeltaEvent(
    history: _history(id),
    operation: OpMethod.add,
    fromSync: true,
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late _FakeAndroidChannelNotifier channel;
  late _FakeHistoryRecorderNotifier recorder;
  late ProviderContainer container;
  late SyncSettings settings;

  /// 已写入剪贴板的内容，按调用顺序记录
  late List<String> copiedContents;

  setUp(() async {
    channel = _FakeAndroidChannelNotifier();
    recorder = _FakeHistoryRecorderNotifier();
    settings = const SyncSettings(reCopyOnScreenUnlocked: true);
    copiedContents = [];

    // 拦截剪贴板插件的 copy 调用，记录写入内容并返回成功
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
      const MethodChannel(_clipboardChannelName),
      (call) async {
        if (call.method == 'copy') {
          final args = (call.arguments as Map).cast<String, dynamic>();
          copiedContents.add(args['content'] as String);
          return true;
        }
        return null;
      },
    );

    container = ProviderContainer(
      overrides: [
        androidChannelProvider.overrideWith(() => channel),
        historyRecorderProvider.overrideWith(() => recorder),
        syncSettingsProvider.overrideWith((ref) async => settings),
      ],
    );
    // 设置项为异步 provider，先预热避免 requireValue 命中加载态
    await container.read(syncSettingsProvider.future);
    // 挂载自动复制服务，使其开始订阅 delta 与屏幕事件流
    container.read(syncAutoCopyProvider);
  });

  tearDown(() {
    container.dispose();
    channel.events.close();
    recorder.deltaEvents.close();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
      const MethodChannel(_clipboardChannelName),
      null,
    );
  });

  /// 等待事件流投递与复制调用完成
  Future<void> settle() async {
    await Future<void>.delayed(Duration.zero);
    await Future<void>.delayed(Duration.zero);
    await Future<void>.delayed(Duration.zero);
  }

  test('亮屏时同步到的记录立即复制', () async {
    recorder.deltaEvents.add(_syncedAdd(10));
    await settle();

    expect(copiedContents, ['content-10']);
  });

  test('锁屏期间同步到的记录照常复制并暂存，解锁后按设置再复制一次', () async {
    channel.events.add(const ScreenClosedEvent());
    await settle();

    recorder.deltaEvents.add(_syncedAdd(10));
    await settle();
    // 锁屏态下仍尝试复制，与 dev 语义一致
    expect(copiedContents, ['content-10']);

    channel.events.add(const ScreenUnlockedEvent());
    await settle();
    // 解锁后按开关重放同一条记录
    expect(copiedContents, ['content-10', 'content-10']);
  });

  test('解锁重放受 reCopyOnScreenUnlocked 开关控制', () async {
    settings = const SyncSettings(reCopyOnScreenUnlocked: false);
    container.invalidate(syncSettingsProvider);
    await container.read(syncSettingsProvider.future);

    channel.events.add(const ScreenClosedEvent());
    await settle();
    recorder.deltaEvents.add(_syncedAdd(10));
    await settle();
    expect(copiedContents, ['content-10']);

    channel.events.add(const ScreenUnlockedEvent());
    await settle();
    // 开关关闭时不重放
    expect(copiedContents, ['content-10']);
  });

  test('锁屏期间多条记录只保留最新一条用于重放', () async {
    channel.events.add(const ScreenClosedEvent());
    await settle();

    recorder.deltaEvents.add(_syncedAdd(10));
    await settle();
    recorder.deltaEvents.add(_syncedAdd(11));
    await settle();
    // 两条都立即复制过
    expect(copiedContents, ['content-10', 'content-11']);

    channel.events.add(const ScreenUnlockedEvent());
    await settle();
    // 重放只复制 id 最大的一条
    expect(copiedContents, ['content-10', 'content-11', 'content-11']);
  });

  test('解锁重放不受 latest 前进影响', () async {
    channel.events.add(const ScreenClosedEvent());
    await settle();

    recorder.deltaEvents.add(_syncedAdd(10));
    await settle();
    // 模拟锁屏期间本机产生更新的记录
    recorder.fakeLatest = _history(99);

    channel.events.add(const ScreenUnlockedEvent());
    await settle();
    // 兜底重放不因 latest 更新而放弃
    expect(copiedContents, ['content-10', 'content-10']);
  });

  test('连续锁屏解锁不重复重放同一条记录', () async {
    channel.events.add(const ScreenClosedEvent());
    await settle();
    recorder.deltaEvents.add(_syncedAdd(10));
    await settle();

    channel.events.add(const ScreenUnlockedEvent());
    await settle();
    // 第一次解锁重放一次
    expect(copiedContents, ['content-10', 'content-10']);

    // 未再收到新记录的情况下重复锁屏解锁，待重放已清空，不应再复制
    channel.events.add(const ScreenClosedEvent());
    await settle();
    channel.events.add(const ScreenUnlockedEvent());
    await settle();
    expect(copiedContents, ['content-10', 'content-10']);
  });

  test('无待重放记录时解锁不触发复制', () async {
    // 未经历锁屏即收到解锁事件，待重放为空
    channel.events.add(const ScreenUnlockedEvent());
    await settle();

    expect(copiedContents, isEmpty);
  });

  test('比 latest 旧的记录不复制', () async {
    recorder.fakeLatest = _history(20);
    recorder.deltaEvents.add(_syncedAdd(10));
    await settle();

    expect(copiedContents, isEmpty);
  });

  test('非 add 或非同步来源的 delta 不复制', () async {
    recorder.deltaEvents.add(
      HistoryDeltaEvent(history: _history(10), operation: OpMethod.add),
    );
    recorder.deltaEvents.add(
      HistoryDeltaEvent(history: _history(11), operation: OpMethod.update, fromSync: true),
    );
    await settle();

    expect(copiedContents, isEmpty);
  });

  test('图片类型在开关关闭时不复制也不待重放', () async {
    settings = const SyncSettings(
      reCopyOnScreenUnlocked: true,
      autoCopyImageAfterSync: false,
    );
    container.invalidate(syncSettingsProvider);
    await container.read(syncSettingsProvider.future);

    channel.events.add(const ScreenClosedEvent());
    await settle();

    // 构造图片记录：content 指向一个已存在的临时文件，避免复制前文件校验失败
    final tempFile = File(p.join(Directory.systemTemp.path, 'sync_auto_copy_test.png'));
    await tempFile.writeAsBytes([1, 2, 3]);
    addTearDown(() async {
      if (await tempFile.exists()) {
        await tempFile.delete();
      }
    });
    recorder.deltaEvents.add(
      HistoryDeltaEvent(
        history: History(
          id: 10,
          uid: 0,
          time: '2026-12-03 00:00:00',
          content: tempFile.path,
          type: HistoryContentType.image.value,
          devId: 'dev',
          top: false,
          sync: true,
          size: 3,
        ),
        operation: OpMethod.add,
        fromSync: true,
      ),
    );
    await settle();
    // 图片开关关闭，锁屏期间不复制
    expect(copiedContents, isEmpty);

    channel.events.add(const ScreenUnlockedEvent());
    await settle();
    // 未进待重放，解锁同样不复制
    expect(copiedContents, isEmpty);
  });

  test('不可复制类型不复制也不待重放', () async {
    channel.events.add(const ScreenClosedEvent());
    await settle();

    // 短信类型且无 extracted 内容时无可用复制类型
    recorder.deltaEvents.add(
      HistoryDeltaEvent(
        history: History(
          id: 10,
          uid: 0,
          time: '2026-12-03 00:00:00',
          content: 'sms-content',
          type: HistoryContentType.sms.value,
          devId: 'dev',
          top: false,
          sync: true,
          size: 0,
        ),
        operation: OpMethod.add,
        fromSync: true,
      ),
    );
    await settle();
    expect(copiedContents, isEmpty);

    channel.events.add(const ScreenUnlockedEvent());
    await settle();
    expect(copiedContents, isEmpty);
  });
}
