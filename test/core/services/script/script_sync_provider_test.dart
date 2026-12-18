import 'package:clipshare/core/database/app_database.dart';
import 'package:clipshare/core/database/app_database_provider.dart';
import 'package:clipshare/core/services/device/local_device_info.dart';
import 'package:clipshare/core/services/script/models/scripts_state.dart';
import 'package:clipshare/core/services/script/script_provider.dart';
import 'package:clipshare/core/services/script/script_sync_provider.dart';
import 'package:clipshare/core/services/transport/message_sync/message_sync_event.dart';
import 'package:clipshare/core/services/transport/message_sync/message_sync_provider.dart';
import 'package:clipshare/shared/enums/sync_source.dart';
import 'package:clipshare/shared/extensions/platform_extension.dart';
import 'package:clipshare/shared/models/history/op_method.dart';
import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

/// 记录同步应用结果的假脚本服务。
class _FakeScriptsNotifier extends ScriptsNotifier {
  final added = <Script>[];
  final removed = <int>[];

  @override
  Future<ScriptsState> build() async => const ScriptsState(scripts: []);

  @override
  void addOrUpdateScript(Script script) {
    added.add(script);
  }

  @override
  void removeScriptFromSync(int id) {
    removed.add(id);
  }
}

final _sender = BaseDeviceInfo(
  guid: 'sender-guid',
  name: 'sender',
  type: PlatformType.windows,
);

Script _script({int version = 5, String name = 'trim'}) {
  return Script(
    id: 1,
    name: name,
    description: '',
    supportedTypes: 'Text',
    scriptContent: 'return { content = params.content }',
    enabled: true,
    order: 1,
    version: version,
  );
}

ScriptSyncEvent _event(Script script, {OpMethod method = OpMethod.add}) {
  return ScriptSyncEvent(
    sender: _sender,
    method: method,
    opId: 99,
    time: '2026-01-01 00:00:00',
    source: SyncSource.direct,
    script: script,
  );
}

void main() {
  late AppDatabase db;
  late _FakeScriptsNotifier fakeScripts;
  late ProviderContainer container;

  setUp(() async {
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
    db = AppDatabase(NativeDatabase.memory());
    fakeScripts = _FakeScriptsNotifier();
    container = ProviderContainer(
      overrides: [
        appDbProvider.overrideWith((ref) async => db),
        scriptsProvider.overrideWith(() => fakeScripts),
      ],
    );
    addTearDown(() async {
      container.dispose();
      await db.close();
    });
  });

  /// 启动同步监听并等待事件流订阅建立。
  Future<void> startSync() async {
    await container.read(appDbProvider.future);
    container.read(messageSyncProvider);
    container.listen(scriptSyncProvider, (_, __) {});
    await pumpEventQueue();
  }

  test('远端新增脚本写入数据库并回传确认', () async {
    await startSync();
    final ackFuture = container
        .read(messageSyncProvider.notifier)
        .pendingAckEvents
        .first;
    final script = _script(version: 5);

    container.read(messageSyncProvider.notifier).emitSync(_event(script));
    final ack = await ackFuture;

    expect(ack, isA<ScriptAckSyncEvent>());
    expect(ack.opId, 99);
    expect(ack.sender.guid, 'sender-guid');
    final row = await db.scriptDao.getById(1);
    expect(row?.name, 'trim');
    expect(row?.version, 5);
    expect(fakeScripts.added.single.id, 1);
  });

  test('本地版本不低于远端时忽略覆盖但仍回传确认', () async {
    await db.scriptDao.addScript(_script(version: 10, name: 'local'));
    await startSync();
    final ackFuture = container
        .read(messageSyncProvider.notifier)
        .pendingAckEvents
        .first;

    container
        .read(messageSyncProvider.notifier)
        .emitSync(_event(_script(version: 5, name: 'remote'), method: OpMethod.update));
    await ackFuture;

    final row = await db.scriptDao.getById(1);
    expect(row?.name, 'local');
    expect(row?.version, 10);
    expect(fakeScripts.added, isEmpty);
  });

  test('远端新版本更新脚本并刷新内存状态', () async {
    await db.scriptDao.addScript(_script(version: 5, name: 'old'));
    await startSync();
    final ackFuture = container
        .read(messageSyncProvider.notifier)
        .pendingAckEvents
        .first;

    container
        .read(messageSyncProvider.notifier)
        .emitSync(_event(_script(version: 8, name: 'new'), method: OpMethod.update));
    await ackFuture;

    final row = await db.scriptDao.getById(1);
    expect(row?.name, 'new');
    expect(row?.version, 8);
    expect(fakeScripts.added.single.name, 'new');
  });

  test('远端删除脚本移除记录并刷新内存状态', () async {
    await db.scriptDao.addScript(_script());
    await startSync();
    final ackFuture = container
        .read(messageSyncProvider.notifier)
        .pendingAckEvents
        .first;

    container
        .read(messageSyncProvider.notifier)
        .emitSync(_event(_script(), method: OpMethod.delete));
    await ackFuture;

    expect(await db.scriptDao.getById(1), isNull);
    expect(fakeScripts.removed, [1]);
  });

  test('删除不存在的脚本也回传确认', () async {
    await startSync();
    final ackFuture = container
        .read(messageSyncProvider.notifier)
        .pendingAckEvents
        .first;

    container
        .read(messageSyncProvider.notifier)
        .emitSync(_event(_script(), method: OpMethod.delete));
    await ackFuture;

    expect(fakeScripts.removed, isEmpty);
  });
}
