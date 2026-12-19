import 'dart:async';

import 'package:clipshare/core/database/app_database.dart';
import 'package:clipshare/core/database/app_database_provider.dart';
import 'package:clipshare/core/services/script/models/scripts_state.dart';
import 'package:clipshare/core/services/script/script_provider.dart';
import 'package:clipshare/features/history/models/history_script_run_state.dart';
import 'package:clipshare/features/history/providers/history_modify_provider.dart';
import 'package:clipshare/features/history/providers/history_script_execution_provider.dart';
import 'package:clipshare/features/history/providers/history_script_override_provider.dart';
import 'package:clipshare/l10n/gen/app_localizations_en.dart';
import 'package:clipshare/l10n/l10n_global.dart';
import 'package:clipshare/shared/enums/history_content_type.dart';
import 'package:clipshare/shared/models/script/script_exec_result.dart';
import 'package:clipshare/shared/models/script/script_item.dart';
import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

/// 可控返回结果的假脚本服务，避免测试依赖真实 Lua 沙箱。
class _FakeScriptsNotifier extends ScriptsNotifier {
  ScriptExecResult result = ScriptExecResult.success(
    const ScriptOutput(content: 'hello'),
  );
  Completer<ScriptExecResult>? gate;

  @override
  Future<ScriptsState> build() async => const ScriptsState(scripts: []);

  @override
  Future<ScriptExecResult> executeScript(
    ScriptItem script,
    Map<String, dynamic> params, {
    required HistoryContentType type,
  }) async {
    final currentGate = gate;
    if (currentGate != null) {
      return currentGate.future;
    }
    return result;
  }
}

/// 记录写回结果的假历史修改服务。
class _FakeHistoryModifyNotifier extends HistoryModifyNotifier {
  History? lastUpdated;

  @override
  void build() {}

  @override
  Future<History?> applyScriptUpdate(History updated) async {
    lastUpdated = updated;
    return updated.copyWith(updateTime: Value(DateTime.now().toString()));
  }
}

History _history({
  int id = 10,
  String content = ' hello ',
}) {
  return History(
    id: id,
    uid: 1,
    time: '2026-01-01 00:00:00',
    content: content,
    type: 'Text',
    devId: 'self',
    top: false,
    sync: true,
    size: content.length,
  );
}

void main() {
  setUp(() {
    l10n = AppLocalizationsEn();
  });

  late AppDatabase db;
  late _FakeScriptsNotifier fakeScripts;
  late _FakeHistoryModifyNotifier fakeModify;
  late ProviderContainer container;

  final script = ScriptItem(
    id: 1,
    name: 'trim',
    description: '',
    supportedTypes: {HistoryContentType.text},
    scriptContent: 'return { content = params.content }',
    enabled: true,
    order: 1,
    version: 1,
  );

  Future<void> seedHistory() async {
    await db.into(db.histories).insert(
          HistoriesCompanion.insert(
            id: const Value(10),
            uid: 1,
            time: '2026-01-01 00:00:00',
            content: ' hello ',
            type: 'Text',
            devId: 'self',
            top: false,
            sync: true,
            size: 7,
          ),
        );
  }

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    await seedHistory();
    fakeScripts = _FakeScriptsNotifier();
    fakeModify = _FakeHistoryModifyNotifier();
    container = ProviderContainer(
      overrides: [
        appDbProvider.overrideWith((ref) async => db),
        scriptsProvider.overrideWith(() => fakeScripts),
        historyModifyProvider.overrideWith(() => fakeModify),
      ],
    );
    addTearDown(() async {
      container.dispose();
      await db.close();
    });
    container.listen(historyScriptExecutionProvider, (_, __) {});
    container.listen(historyScriptOverridesProvider, (_, __) {});
  });

  test('persist=false 仅写入临时覆盖，不修改数据库', () async {
    fakeScripts.result = ScriptExecResult.success(
      const ScriptOutput(content: 'hello', persist: false),
    );

    final outcome = await container
        .read(historyScriptExecutionProvider.notifier)
        .run(_history(), script);

    expect(outcome, isNotNull);
    expect(outcome!.status, HistoryScriptRunStatus.success);
    expect(outcome.updatedHistory, isNull);
    expect(
      container.read(historyScriptOverridesProvider)[10]?.content,
      'hello',
    );
    expect(fakeModify.lastUpdated, isNull);
    final row = await db.historyDao.getById(10);
    expect(row?.content, ' hello ');
    expect(container.read(historyScriptExecutionProvider), isEmpty);
  });

  test('persist=true 写回历史并清理临时覆盖', () async {
    fakeScripts.result = ScriptExecResult.success(
      const ScriptOutput(content: 'hello', persist: true),
    );

    final outcome = await container
        .read(historyScriptExecutionProvider.notifier)
        .run(_history(), script);

    expect(outcome, isNotNull);
    expect(outcome!.status, HistoryScriptRunStatus.success);
    expect(fakeModify.lastUpdated?.content, 'hello');
    expect(fakeModify.lastUpdated?.size, 5);
    expect(container.read(historyScriptOverridesProvider), isEmpty);
  });

  test('输出未变化时不写回也不生成临时覆盖', () async {
    fakeScripts.result = ScriptExecResult.success(
      const ScriptOutput(content: ' hello ', persist: true),
    );

    final outcome = await container
        .read(historyScriptExecutionProvider.notifier)
        .run(_history(), script);

    expect(outcome, isNotNull);
    expect(outcome!.status, HistoryScriptRunStatus.success);
    expect(fakeModify.lastUpdated, isNull);
    expect(container.read(historyScriptOverridesProvider), isEmpty);
  });

  test('脚本返回失败结果时保留错误信息', () async {
    fakeScripts.result = ScriptExecResult.error('boom');

    final outcome = await container
        .read(historyScriptExecutionProvider.notifier)
        .run(_history(), script);

    expect(outcome, isNotNull);
    expect(outcome!.status, HistoryScriptRunStatus.failed);
    expect(outcome.errorMessage, 'boom');
    expect(container.read(historyScriptExecutionProvider), isEmpty);
  });

  test('执行期间记录执行状态并拒绝同记录并发执行', () async {
    final gate = Completer<ScriptExecResult>();
    fakeScripts.gate = gate;
    final notifier = container.read(historyScriptExecutionProvider.notifier);

    final future = notifier.run(_history(), script);
    await Future<void>.delayed(Duration.zero);
    expect(
      container.read(historyScriptExecutionProvider)[10]?.scriptName,
      'trim',
    );
    final busy = await notifier.run(_history(), script);
    expect(busy, isNull);

    gate.complete(
      ScriptExecResult.success(const ScriptOutput(content: 'x')),
    );
    final outcome = await future;
    expect(outcome, isNotNull);
    expect(outcome!.status, HistoryScriptRunStatus.success);
    expect(container.read(historyScriptExecutionProvider), isEmpty);
  });

  test('执行期间记录被删除时按取消处理且不写入结果', () async {
    final gate = Completer<ScriptExecResult>();
    fakeScripts.gate = gate;
    final future = container
        .read(historyScriptExecutionProvider.notifier)
        .run(_history(), script);
    await Future<void>.delayed(Duration.zero);
    await db.historyDao.deleteHistory(10);

    gate.complete(
      ScriptExecResult.success(const ScriptOutput(content: 'done')),
    );
    final outcome = await future;
    expect(outcome, isNull);
    expect(container.read(historyScriptOverridesProvider), isEmpty);
    expect(fakeModify.lastUpdated, isNull);
  });
}
