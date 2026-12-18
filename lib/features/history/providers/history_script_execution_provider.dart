import 'package:clipshare/core/database/app_database_provider.dart';
import 'package:clipshare/core/database/tables/history.dart';
import 'package:clipshare/core/services/script/script_executor.dart';
import 'package:clipshare/core/services/script/script_provider.dart';
import 'package:clipshare/l10n/l10n.dart';
import 'package:clipshare/shared/enums/history_content_type.dart';
import 'package:clipshare/shared/models/script/script_item.dart';
import 'package:clipshare/shared/utils/log.dart';
import 'package:drift/drift.dart' show Value;
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../models/history_script_run_state.dart';
import 'history_modify_provider.dart';
import 'history_script_override_provider.dart';

part 'history_script_execution_provider.g.dart';

/// 历史记录上的脚本执行编排与执行中状态管理。
///
/// 状态按历史 id 维度记录，卡片与菜单据此展示执行中效果并禁用脚本子菜单；
/// 异步结果返回后按脚本的 persist 标记写库或写入临时覆盖。
@Riverpod(keepAlive: true)
class HistoryScriptExecutionNotifier extends _$HistoryScriptExecutionNotifier {
  static const tag = 'HistoryScriptExecutionNotifier';

  ScriptsNotifier get _scripts => ref.read(scriptsProvider.notifier);

  HistoryScriptOverridesNotifier get _scriptOverrides =>
      ref.read(historyScriptOverridesProvider.notifier);

  HistoryModifyNotifier get _historyModify =>
      ref.read(historyModifyProvider.notifier);

  @override
  Map<int, HistoryScriptRunInfo> build() => const <int, HistoryScriptRunInfo>{};

  /// 在指定历史上执行脚本。
  Future<HistoryScriptRunOutcome> run(History history, ScriptItem script) async {
    final historyId = history.id;
    if (state.containsKey(historyId)) {
      return const HistoryScriptRunOutcome(HistoryScriptRunStatus.busy);
    }
    final type = HistoryContentType.parse(history.type);
    if (!script.supportsType(type)) {
      return HistoryScriptRunOutcome(
        HistoryScriptRunStatus.failed,
        errorMessage: l10n.scriptNoAvailable,
      );
    }
    final base = ref.read(historyScriptOverridesProvider)[historyId] ?? history;
    state = Map<int, HistoryScriptRunInfo>.unmodifiable({
      ...state,
      historyId: HistoryScriptRunInfo(
        scriptId: script.id,
        scriptName: script.name,
      ),
    });
    try {
      // 异步执行期间记录可能已被删除，结果返回前再确认记录仍存在。
      final db = await ref.read(appDbProvider.future);
      final result = await _scripts.executeScript(
        script,
        buildScriptParams(base),
        type: type,
      );
      final exists = await db.historyDao.getById(historyId);
      if (exists == null) {
        return const HistoryScriptRunOutcome(HistoryScriptRunStatus.cancelled);
      }
      if (!result.success) {
        return HistoryScriptRunOutcome(
          HistoryScriptRunStatus.failed,
          errorMessage: result.errorMsg,
        );
      }
      final output = result.output!;
      var updated = base.copyWith(
        content: output.content,
        size: output.content.length,
      );
      if (output.hasExtracted) {
        updated = updated.copyWith(extracted: Value(output.extracted));
      }
      final changed =
          updated.content != base.content || updated.extracted != base.extracted;
      if (!changed) {
        return const HistoryScriptRunOutcome(HistoryScriptRunStatus.unchanged);
      }
      if (!output.persist) {
        _scriptOverrides.setOverride(updated);
        return HistoryScriptRunOutcome(
          HistoryScriptRunStatus.temporary,
          updatedHistory: updated,
        );
      }
      final saved = await _historyModify.applyScriptUpdate(updated);
      if (saved == null) {
        return const HistoryScriptRunOutcome(HistoryScriptRunStatus.cancelled);
      }
      _scriptOverrides.removeOverride(historyId);
      return HistoryScriptRunOutcome(
        HistoryScriptRunStatus.saved,
        updatedHistory: saved,
      );
    } catch (err, stack) {
      logger.error(tag, err, stack);
      return HistoryScriptRunOutcome(
        HistoryScriptRunStatus.failed,
        errorMessage: '$err',
      );
    } finally {
      final next = Map<int, HistoryScriptRunInfo>.from(state)
        ..remove(historyId);
      state = Map<int, HistoryScriptRunInfo>.unmodifiable(next);
    }
  }
}
