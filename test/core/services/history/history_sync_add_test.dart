import 'dart:convert';

import 'package:clipshare/core/database/app_database.dart';
import 'package:clipshare/core/database/app_database_provider.dart';
import 'package:clipshare/core/platform/channels/android/android_channel_provider.dart';
import 'package:clipshare/core/runtime/snowflake/id_provider.dart';
import 'package:clipshare/core/services/clipboard/clipboard_source_provider.dart';
import 'package:clipshare/core/services/device/device_provider.dart';
import 'package:clipshare/core/services/device/local_device_info.dart';
import 'package:clipshare/core/services/history/history_event.dart';
import 'package:clipshare/core/services/history/history_recorder_provider.dart';
import 'package:clipshare/core/services/history/history_sync_provider.dart';
import 'package:clipshare/core/services/tag/tag_provider.dart';
import 'package:clipshare/core/services/transport/enums/msg_type.dart';
import 'package:clipshare/core/services/transport/message_sender/message_sender_provider.dart';
import 'package:clipshare/core/services/transport/message_sync/message_sync_event.dart';
import 'package:clipshare/core/services/transport/message_sync/message_sync_provider.dart';
import 'package:clipshare/core/settings/clipboard/clipboard_settings.dart';
import 'package:clipshare/core/settings/clipboard/clipboard_settings_provider.dart';
import 'package:clipshare/l10n/gen/app_localizations_en.dart';
import 'package:clipshare/l10n/l10n.dart';
import 'package:clipshare/l10n/l10n_global.dart';
import 'package:clipshare/shared/enums/history_content_type.dart';
import 'package:clipshare/shared/enums/sync_source.dart';
import 'package:clipshare/shared/extensions/platform_extension.dart';
import 'package:clipshare/shared/models/history/op_method.dart';
import 'package:clipshare/shared/models/app/version.dart';
import 'package:clipshare/shared/utils/snowflake.dart';
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/history_notifier_fakes.dart';

final _sender = BaseDeviceInfo(
  guid: 'sender-guid',
  name: 'sender',
  type: PlatformType.windows,
);

class _FakeAndroidChannel extends AndroidChannelNotifier {
  final broadcasts = <(HistoryContentType, String, String, String)>[];

  @override
  void build() {}

  @override
  void sendHistoryChangedBroadcast(
    HistoryContentType type,
    String content,
    String fromDevId,
    String fromDevName,
  ) {
    broadcasts.add((type, content, fromDevId, fromDevName));
  }
}

class _RecordingTagNotifier extends TagNotifier {
  final added = <(int hisId, String tagName, bool notifyPeers)>[];

  @override
  Future<TagState> build() async => const TagState(tagsByHisId: {}, tagNameCount: {});

  @override
  Future<bool> add(HistoryTag tag, {bool notifyPeers = true}) async {
    added.add((tag.hisId, tag.tagName, notifyPeers));
    return true;
  }
}

class _RecordingMessageSender extends MessageSenderNotifier {
  final requests = <(String devId, MsgType type, Map<String, dynamic> data)>[];

  @override
  void build() {}

  @override
  Future<void> sendToDevice(
    String devId,
    MsgType key,
    Map<String, dynamic> data, {
    bool onlyPaired = true,
    AppVersion? peerMinVersion,
  }) async {
    requests.add((devId, key, data));
  }
}

History _history({
  required int id,
  required HistoryContentType type,
  required String content,
  String? source,
}) {
  return History(
    id: id,
    uid: 0,
    time: '2026-12-25 12:00:00',
    content: content,
    type: type.value,
    devId: _sender.guid,
    top: false,
    sync: false,
    size: content.length,
    source: source,
  );
}

void main() {
  setUp(() {
    l10n = AppLocalizationsEn();
  });

  Future<
      ({
        ProviderContainer container,
        AppDatabase db,
        _FakeAndroidChannel channel,
        _RecordingTagNotifier tag,
        _RecordingMessageSender sender,
      })> create({
    int recordMaxLength = 1000,
    bool sendBroadcastOnAdd = true,
  }) async {
    final db = AppDatabase(NativeDatabase.memory());
    final channel = _FakeAndroidChannel();
    final tag = _RecordingTagNotifier();
    final sender = _RecordingMessageSender();
    final container = ProviderContainer(
      overrides: [
        appDbProvider.overrideWith((ref) async => db),
        idProvider.overrideWith((ref) => Snowflake(1)),
        deviceProvider.overrideWith(FakeDeviceNotifier.new),
        clipboardSettingsProvider.overrideWith(
          (ref) async => ClipboardSettings(
            recordMaxLength: recordMaxLength,
            sendBroadcastOnAdd: sendBroadcastOnAdd,
          ),
        ),
        clipboardSourceProvider.overrideWith(FakeClipboardSourceNotifier.new),
        tagProvider.overrideWith(() => tag),
        androidChannelProvider.overrideWith(() => channel),
        messageSenderProvider.overrideWith(() => sender),
      ],
    );
    addTearDown(() async {
      container.dispose();
      await db.close();
    });
    await container.read(appDbProvider.future);
    await container.read(clipboardSettingsProvider.future);
    await container.read(clipboardSourceProvider.future);
    await container.read(tagProvider.future);
    await container.read(historyRecorderProvider.future);
    container.read(historySyncProvider);
    await pumpEventQueue();
    return (container: container, db: db, channel: channel, tag: tag, sender: sender);
  }

  Future<HistoryDeltaEvent> emitAddAndWaitAck(
    ProviderContainer container,
    History history, {
    required int opId,
  }) async {
    final recorder = container.read(historyRecorderProvider.notifier);
    final deltaFuture = recorder.events
        .firstWhere((event) => event.isAdd && event.history.id == history.id)
        .timeout(const Duration(seconds: 5));
    final ackFuture = container
        .read(messageSyncProvider.notifier)
        .pendingAckEvents
        .firstWhere((ack) => ack.opId == opId)
        .timeout(const Duration(seconds: 5));
    container.read(messageSyncProvider.notifier).emitSync(
          HistorySyncEvent(
            sender: _sender,
            method: OpMethod.add,
            opId: opId,
            time: history.time,
            source: SyncSource.direct,
            history: history,
          ),
        );
    await ackFuture;
    return deltaFuture;
  }

  test('同步新增短信历史写入默认标签、广播并请求缺失来源，不生成操作记录', () async {
    final ctx = await create();
    final history = _history(
      id: 501,
      type: HistoryContentType.sms,
      content: 'sms code 1234',
      source: 'com.demo',
    );

    final delta = await emitAddAndWaitAck(ctx.container, history, opId: 7001);

    final saved = await ctx.db.historyDao.getById(501);
    expect(saved, isNotNull);
    expect(saved?.sync, isTrue);
    expect(delta.fromSync, isTrue);
    expect(ctx.tag.added, [(501, l10n.sms, false)]);
    expect(ctx.channel.broadcasts, hasLength(1));
    expect(ctx.channel.broadcasts.single.$2, 'sms code 1234');
    expect(ctx.channel.broadcasts.single.$3, _sender.guid);
    expect(ctx.sender.requests, hasLength(1));
    expect(ctx.sender.requests.single.$1, _sender.guid);
    expect(ctx.sender.requests.single.$2, MsgType.reqAppInfo);
    expect(ctx.sender.requests.single.$3, {'appId': 'com.demo'});
    expect(await ctx.db.select(ctx.db.operationRecords).get(), isEmpty);
  });

  test('同步新增通知历史写入通知默认标签', () async {
    final ctx = await create();
    final content = jsonEncode({'pkg': 'com.demo', 'title': 't', 'content': 'c'});
    final history = _history(id: 502, type: HistoryContentType.notification, content: content);

    await emitAddAndWaitAck(ctx.container, history, opId: 7002);

    expect(await ctx.db.historyDao.getById(502), isNotNull);
    expect(ctx.tag.added, [(502, l10n.notification, false)]);
  });

  test('同步新增超长文本被忽略但仍回 ACK，不写库不广播', () async {
    final ctx = await create(recordMaxLength: 10);
    final history = _history(
      id: 503,
      type: HistoryContentType.text,
      content: 'x' * 20,
    );

    final ackFuture = ctx.container
        .read(messageSyncProvider.notifier)
        .pendingAckEvents
        .firstWhere((ack) => ack.opId == 7003)
        .timeout(const Duration(seconds: 5));
    ctx.container.read(messageSyncProvider.notifier).emitSync(
          HistorySyncEvent(
            sender: _sender,
            method: OpMethod.add,
            opId: 7003,
            time: history.time,
            source: SyncSource.direct,
            history: history,
          ),
        );
    await ackFuture;

    expect(await ctx.db.historyDao.getById(503), isNull);
    expect(ctx.channel.broadcasts, isEmpty);
    expect(ctx.tag.added, isEmpty);
  });

  test('关闭新增广播时不同步发送广播', () async {
    final ctx = await create(sendBroadcastOnAdd: false);
    final history = _history(id: 504, type: HistoryContentType.text, content: 'hello');
    await emitAddAndWaitAck(ctx.container, history, opId: 7004);

    expect(ctx.channel.broadcasts, isEmpty);
    expect(await ctx.db.historyDao.getById(504), isNotNull);
  });
}
