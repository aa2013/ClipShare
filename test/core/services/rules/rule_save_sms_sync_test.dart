import 'package:clipshare/core/database/app_database.dart';
import 'package:clipshare/core/database/app_database_provider.dart';
import 'package:clipshare/core/database/tables/rule.dart';
import 'package:clipshare/core/runtime/snowflake/id_provider.dart';
import 'package:clipshare/core/services/device/local_device_info_provider.dart';
import 'package:clipshare/core/services/operation_record/operation_record_cleanup_provider.dart';
import 'package:clipshare/core/services/rules/models/rule_state.dart';
import 'package:clipshare/core/services/rules/rules_provider.dart';
import 'package:clipshare/core/services/transport/message_sync/sync_push_provider.dart';
import 'package:clipshare/shared/enums/rule/rule_content_type.dart';
import 'package:clipshare/shared/enums/rule/rule_trigger.dart';
import 'package:clipshare/shared/enums/support_platform.dart';
import 'package:clipshare/shared/utils/snowflake.dart';
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/history_notifier_fakes.dart';

/// 隔离 Lua 运行时并记录短信同步准备调用。
class _TestRulesExecutor extends RulesExecutorNotifier {
  var smsReadyCalls = 0;
  bool? lastShowDialog;

  @override
  Future<RuleState> build() async => const RuleState(rules: [], scriptModules: []);

  @override
  Future<bool> ensureSmsSyncReady({
    bool requestPermission = false,
    bool showDialog = false,
  }) async {
    smsReadyCalls++;
    lastShowDialog = showDialog;
    return true;
  }

  @override
  (bool success, String hash, String? error) loadLuaUserFunc(
    String funcName,
    String code, {
    String? hash,
    bool isTest = false,
  }) {
    return (true, hash ?? funcName, null);
  }
}

class _FakeOperationRecordCleanup extends OperationRecordCleanup {
  @override
  void build() {}

  @override
  Future<void> deleteByDataWithCascade(String data) async {}
}

Rule _smsRule() {
  return emptyRule().copyWith(
    id: 1,
    name: 'sms-rule',
    platforms: SupportPlatForm.android.name,
    trigger: RuleTrigger.onSms.name,
    type: RuleContentType.regex.name,
    regexMain: '.*',
    version: 1,
    order: 1,
    enabled: true,
  );
}

void main() {
  test('保存单条规则后触发短信同步准备并显示授权引导', () async {
    final db = AppDatabase(NativeDatabase.memory());
    final syncPush = FakeSyncPushNotifier();
    final executor = _TestRulesExecutor();
    final container = ProviderContainer(
      overrides: [
        appDbProvider.overrideWith((ref) async => db),
        idProvider.overrideWith((ref) => Snowflake(1)),
        localDeviceInfoProvider.overrideWith((ref) async => fakeLocalDeviceInfo()),
        syncPushProvider.overrideWith(() => syncPush),
        operationRecordCleanupProvider.overrideWith(_FakeOperationRecordCleanup.new),
        rulesExecutorProvider.overrideWith(() => executor),
      ],
    );
    addTearDown(() async {
      container.dispose();
      await db.close();
    });
    await container.read(appDbProvider.future);
    await container.read(localDeviceInfoProvider.future);
    await container.read(rulesExecutorProvider.future);

    final rule = _smsRule();
    await db.ruleDao.addRule(rule);
    executor.addOrUpdateRule(rule);
    final item = container.read(rulesExecutorProvider).requireValue.rules.first;
    final callsBefore = executor.smsReadyCalls;

    final saved = await executor.saveRule(item);

    expect(saved, isTrue);
    expect(executor.smsReadyCalls, callsBefore + 1);
    expect(executor.lastShowDialog, isTrue);
    expect((await db.ruleDao.getById(1))?.name, 'sms-rule');
  });
}
