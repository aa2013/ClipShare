import 'package:clipshare/core/database/app_database.dart';
import 'package:clipshare/core/database/app_database_provider.dart';
import 'package:clipshare/core/database/tables/rule.dart';
import 'package:clipshare/core/extensions/ref_extension.dart';
import 'package:clipshare/core/services/device/local_device_info.dart';
import 'package:clipshare/core/services/operation_record/operation_record_cleanup_provider.dart';
import 'package:clipshare/core/services/rules/models/rule_state.dart';
import 'package:clipshare/core/services/rules/rule_sync_provider.dart';
import 'package:clipshare/core/services/rules/rules_provider.dart';
import 'package:clipshare/core/services/rules/script_module_sync_provider.dart';
import 'package:clipshare/core/services/transport/message_sync/message_sync_event.dart';
import 'package:clipshare/core/services/transport/message_sync/message_sync_provider.dart';
import 'package:clipshare/shared/enums/rule/rule_script_language.dart';
import 'package:clipshare/shared/enums/sync_source.dart';
import 'package:clipshare/shared/extensions/platform_extension.dart';
import 'package:clipshare/shared/models/history/module.dart';
import 'package:clipshare/shared/models/history/op_method.dart';
import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

final _sender = BaseDeviceInfo(
  guid: 'sender-guid',
  name: 'sender',
  type: PlatformType.windows,
);

class _FakeRulesExecutor extends RulesExecutorNotifier {
  final rules = <Rule>[];
  final removedRuleIds = <int>[];
  final modules = <ScriptModule>[];
  final removedModuleNames = <String>[];

  @override
  Future<RuleState> build() async => const RuleState(rules: [], scriptModules: []);

  @override
  void addOrUpdateRule(Rule rule) {
    rules.add(rule);
  }

  @override
  void removeRule(int id) {
    removedRuleIds.add(id);
  }

  @override
  void addOrUpdateRuleLib(ScriptModule module) {
    modules.add(module);
  }

  @override
  void removeScriptModule(String moduleName) {
    removedModuleNames.add(moduleName);
  }
}

/// 记录清理调用并执行真实 DAO 级联删除（不触发云端存储客户端）。
class _FakeOperationRecordCleanup extends OperationRecordCleanup {
  final deletedData = <String>[];

  @override
  void build() {}

  @override
  Future<void> deleteByDataWithCascade(String data) async {
    deletedData.add(data);
    await ref.operationRecordDao.deleteByDataWithCascade(data);
  }
}

Rule _rule(int version, {int id = 1}) {
  return emptyRule().copyWith(id: id, name: 'rule', version: version, order: 1);
}

ScriptModule _module(int version) {
  return ScriptModule(
    moduleName: 'utils',
    displayName: 'Utils',
    language: RuleScriptLanguage.lua,
    source: 'return {}',
    version: version,
  );
}

Future<void> _insertOpRecord(AppDatabase db, int id, String data, Module module) async {
  await db.operationRecordDao.add(
    OperationRecord(
      id: id,
      uid: 0,
      devId: 'self',
      module: module,
      moduleEn: module.name,
      method: OpMethod.delete,
      data: data,
      time: '2026-12-24 19:00:00',
      storageSync: null,
    ),
  );
}

void main() {
  late AppDatabase db;
  late ProviderContainer container;
  late _FakeRulesExecutor executor;
  late _FakeOperationRecordCleanup cleanup;

  setUp(() async {
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
    db = AppDatabase(NativeDatabase.memory());
    executor = _FakeRulesExecutor();
    cleanup = _FakeOperationRecordCleanup();
    container = ProviderContainer(
      overrides: [
        appDbProvider.overrideWith((ref) async => db),
        rulesExecutorProvider.overrideWith(() => executor),
        operationRecordCleanupProvider.overrideWith(() => cleanup),
      ],
    );
    await container.read(appDbProvider.future);
    await container.read(rulesExecutorProvider.future);
    container.read(ruleSyncProvider);
    container.read(scriptModuleSyncProvider);
    await pumpEventQueue();
  });

  tearDown(() async {
    container.dispose();
    await db.close();
  });

  Future<void> emitAndWaitAck(MessageSyncEvent event) async {
    final ackFuture = container
        .read(messageSyncProvider.notifier)
        .pendingAckEvents
        .firstWhere((e) => e.opId == event.opId)
        .timeout(const Duration(seconds: 5));
    container.read(messageSyncProvider.notifier).emitSync(event);
    await ackFuture;
  }

  test('规则远端更新与删除应用成功后清理本地旧操作记录', () async {
    await db.ruleDao.addRule(_rule(1));
    await _insertOpRecord(db, 101, '1', Module.rule);

    await emitAndWaitAck(
      RuleSyncEvent(
        sender: _sender,
        method: OpMethod.update,
        opId: 1001,
        time: '2026-12-24 19:00:01',
        source: SyncSource.direct,
        rule: _rule(2),
      ),
    );
    expect((await db.ruleDao.getById(1))?.version, 2);
    expect(await db.operationRecordDao.getByData('1'), isEmpty);
    expect(executor.rules.map((r) => r.version), [2]);

    await _insertOpRecord(db, 102, '1', Module.rule);
    await emitAndWaitAck(
      RuleSyncEvent(
        sender: _sender,
        method: OpMethod.delete,
        opId: 1002,
        time: '2026-12-24 19:00:02',
        source: SyncSource.direct,
        rule: _rule(2),
      ),
    );
    expect(await db.ruleDao.getById(1), isNull);
    expect(await db.operationRecordDao.getByData('1'), isEmpty);
    expect(executor.removedRuleIds, [1]);
    expect(cleanup.deletedData, ['1', '1']);
  });

  test('规则本地版本更新忽略远端旧数据时保留本地操作记录', () async {
    await db.ruleDao.addRule(_rule(5));
    await _insertOpRecord(db, 103, '1', Module.rule);

    await emitAndWaitAck(
      RuleSyncEvent(
        sender: _sender,
        method: OpMethod.update,
        opId: 1003,
        time: '2026-12-24 19:00:03',
        source: SyncSource.direct,
        rule: _rule(3),
      ),
    );

    expect((await db.ruleDao.getById(1))?.version, 5);
    expect(await db.operationRecordDao.getByData('1'), hasLength(1));
    expect(cleanup.deletedData, isEmpty);
  });

  test('脚本模块远端更新与删除应用成功后按模块名清理操作记录', () async {
    await db.scriptModuleDao.addModule(_module(1));
    await _insertOpRecord(db, 104, 'utils', Module.scriptModule);

    await emitAndWaitAck(
      ScriptModuleSyncEvent(
        sender: _sender,
        method: OpMethod.update,
        opId: 1004,
        time: '2026-12-24 19:00:04',
        source: SyncSource.direct,
        scriptModule: _module(2),
      ),
    );
    expect((await db.scriptModuleDao.getByName('utils'))?.version, 2);
    expect(await db.operationRecordDao.getByData('utils'), isEmpty);

    await _insertOpRecord(db, 105, 'utils', Module.scriptModule);
    await emitAndWaitAck(
      ScriptModuleSyncEvent(
        sender: _sender,
        method: OpMethod.delete,
        opId: 1005,
        time: '2026-12-24 19:00:05',
        source: SyncSource.direct,
        scriptModule: _module(2),
      ),
    );
    expect(await db.scriptModuleDao.getByName('utils'), isNull);
    expect(await db.operationRecordDao.getByData('utils'), isEmpty);
    expect(executor.modules.map((m) => m.version), [2]);
    expect(executor.removedModuleNames, ['utils']);
  });
}
