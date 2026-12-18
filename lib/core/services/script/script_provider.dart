import 'package:clipshare/core/database/dao/operation_record_dao.dart';
import 'package:clipshare/core/database/dao/script_dao.dart';
import 'package:clipshare/core/database/tables/operation_record.dart';
import 'package:clipshare/core/database/tables/script.dart';
import 'package:clipshare/core/extensions/ref_extension.dart';
import 'package:clipshare/core/runtime/snowflake/id_provider.dart';
import 'package:clipshare/core/services/device/local_device_info.dart';
import 'package:clipshare/core/services/device/local_device_info_provider.dart';
import 'package:clipshare/core/services/operation_record/operation_record_cleanup_provider.dart';
import 'package:clipshare/core/services/rules/rules_provider.dart';
import 'package:clipshare/core/services/script/script_executor.dart';
import 'package:clipshare/core/services/transport/message_sync/sync_push_provider.dart';
import 'package:clipshare/l10n/l10n.dart';
import 'package:clipshare/shared/enums/history_content_type.dart';
import 'package:clipshare/shared/extensions/time_extension.dart';
import 'package:clipshare/shared/models/script/script_exec_result.dart';
import 'package:clipshare/shared/models/script/script_item.dart';
import 'package:clipshare/shared/utils/log.dart';
import 'package:clipshare/shared/utils/snowflake.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import 'models/scripts_state.dart';

part 'script_provider.g.dart';

/// 自定义脚本服务：数据库读写、Lua 函数注册、脚本执行与同步操作记录。
@Riverpod(keepAlive: true)
class ScriptsNotifier extends _$ScriptsNotifier {
  static const tag = 'ScriptsNotifier';

  ScriptDao get _scriptDao => ref.scriptDao;

  OperationRecordDao get _opRecordDao => ref.operationRecordDao;

  OperationRecordCleanup get _opRecordCleanup => ref.read(operationRecordCleanupProvider.notifier);

  SyncPushNotifier get _syncPushNotifier => ref.read(syncPushProvider.notifier);

  Snowflake get _idGenerator => ref.read(idProvider);

  LocalDeviceInfo get _localDevInfo => ref.read(localDeviceInfoProvider).requireValue;

  RulesExecutorNotifier get _rulesExecutor => ref.read(rulesExecutorProvider.notifier);

  List<ScriptItem> _scripts = [];
  ScriptItem? _selectedScript;
  bool _activeItemChanged = false;

  @override
  Future<ScriptsState> build() async {
    // 依赖规则执行器完成 Lua 运行时初始化后再注册脚本函数。
    await ref.read(rulesExecutorProvider.future);
    final rows = await _scriptDao.getAll();
    _scripts = rows.map((row) => row.toModel()).toList();
    _loadAllLuaFuncs();
    return _buildState();
  }

  ScriptsState _buildState() {
    return ScriptsState(
      scripts: List<ScriptItem>.from(_scripts),
      selectedScript: _selectedScript?.copy(),
      activeItemChanged: _activeItemChanged,
    );
  }

  void _updateState() {
    state = AsyncData(_buildState());
  }

  static int _compareScripts(ScriptItem a, ScriptItem b) {
    final order = a.order.compareTo(b.order);
    if (order != 0) {
      return order;
    }
    return a.id.compareTo(b.id);
  }

  /// 将脚本正文加载到 Lua 沙箱；失败仅记录日志，执行时再返回错误。
  void _loadLuaFunc(ScriptItem item) {
    final (success, _, error) = _rulesExecutor.loadLuaUserFunc(
      'script_${item.id}',
      item.scriptContent,
      hash: scriptLuaHash(item.id),
    );
    if (!success) {
      logger.warn(
        tag,
        'load script lua function failed! id=${item.id}, name=${item.name}, error=$error',
      );
    }
  }

  void _loadAllLuaFuncs() {
    for (final item in _scripts) {
      _loadLuaFunc(item);
    }
  }

  /// 编译检查脚本正文，返回错误信息；合法返回 null。
  String? compileScript(String code) {
    return _rulesExecutor.compileLuaUserCode(code);
  }

  /// 以测试内容运行脚本，返回解析后的输出与日志。
  Future<ScriptExecResult> testScript({
    required String code,
    required String content,
    HistoryContentType type = .text,
  }) async {
    final runResult = await _rulesExecutor.runLuaTestCode(
      code,
      {
        'id': 0,
        'type': type.name,
        'content': content,
        'extracted': null,
        'source': null,
      },
    );
    if (runResult.error != null) {
      return ScriptExecResult.error(
        runResult.error!,
        outputs: runResult.outputs,
      );
    }
    final parsed = parseScriptOutput(runResult.result, type: type);
    if (!parsed.success) {
      return ScriptExecResult.error(
        parsed.errorMsg ?? l10n.scriptInvalidResult,
        outputs: runResult.outputs,
      );
    }
    return ScriptExecResult.success(parsed.output!, outputs: runResult.outputs);
  }

  /// 执行已保存脚本，输入参数由调用方按历史快照构造。
  Future<ScriptExecResult> executeScript(
    ScriptItem script,
    Map<String, dynamic> params, {
    required HistoryContentType type,
  }) async {
    try {
      final raw = await _rulesExecutor.invokeLuaUserFunc(
        scriptLuaHash(script.id),
        params,
      );
      return parseScriptOutput(raw, type: type);
    } catch (err, stack) {
      logger.error(tag, err, stack);
      return ScriptExecResult.error('$err');
    }
  }

  /// 保存新增或编辑后的脚本，刷新 Lua 函数并写入同步操作记录。
  Future<bool> saveScript(ScriptItem origin, ScriptItem newValue) async {
    final item = newValue.copy()
      ..version = DateTime.now().yyyyMMddHHmmss
      ..isNewData = false;
    final row = scriptFromItem(item);
    try {
      final cnt = origin.isNewData
          ? await _scriptDao.addScript(row)
          : await _scriptDao.updateScript(row);
      if (cnt == 0) {
        return false;
      }
      final index = _scripts.indexWhere((e) => e.id == item.id);
      if (index < 0) {
        _scripts.add(item);
      } else {
        _scripts[index] = item;
      }
      _scripts.sort(_compareScripts);
      final selected = _selectedScript;
      if (selected != null && selected.id == item.id) {
        _selectedScript = item.copy();
      }
      _loadLuaFunc(item);

      await _opRecordCleanup.deleteByDataWithCascade(item.id.toString());
      final opRecord = newOperationRecord(
        _idGenerator,
        _localDevInfo.baseDeviceInfo,
        .script,
        .add,
        item.id,
      );
      await _opRecordDao.add(opRecord);
      await _syncPushNotifier.pushRecord(opRecord);
      _updateState();
      return true;
    } catch (err, stack) {
      logger.error(tag, err, stack);
      return false;
    }
  }

  /// 删除脚本；未保存草稿仅移除内存条目，已保存条目同步写入删除操作记录。
  Future<bool> deleteScript(ScriptItem item) async {
    try {
      if (!item.isNewData && item.version > 0) {
        final removed = await _scriptDao.remove(item.id);
        if (removed == null || removed == 0) {
          return false;
        }
        await _opRecordCleanup.deleteByDataWithCascade(item.id.toString());
        final opRecord = newOperationRecord(
          _idGenerator,
          _localDevInfo.baseDeviceInfo,
          .script,
          .delete,
          item.id,
        );
        await _opRecordDao.add(opRecord);
        await _syncPushNotifier.pushRecord(opRecord);
      }
      _scripts.removeWhere((e) => e.id == item.id);
      _rulesExecutor.removeLuaUserFun(scriptLuaHash(item.id));
      if (_selectedScript?.id == item.id) {
        _selectedScript = _scripts.isEmpty ? null : _scripts.first.copy();
        _activeItemChanged = false;
      }
      _updateState();
      return true;
    } catch (err, stack) {
      logger.error(tag, err, stack);
      return false;
    }
  }

  /// 加入未保存草稿并选中。
  void addDraftScript(ScriptItem item) {
    _scripts.add(item);
    _scripts.sort(_compareScripts);
    _selectedScript = item.copy();
    _activeItemChanged = false;
    _updateState();
  }

  /// 丢弃未保存草稿；已保存条目不受影响。
  void discardDraftScript(ScriptItem item) {
    if (!item.isNewData) {
      return;
    }
    _scripts.removeWhere((e) => e.id == item.id);
    if (_selectedScript?.id == item.id) {
      _selectedScript = _scripts.isEmpty ? null : _scripts.first.copy();
    }
    _activeItemChanged = false;
    _updateState();
  }

  /// 更新当前选中的脚本副本。
  void updateSelectedScript(ScriptItem? item) {
    _selectedScript = item?.copy();
    _updateState();
  }

  /// 更新是否存在未保存修改。
  void updateActiveItemChanged(bool changed) {
    if (_activeItemChanged == changed) {
      return;
    }
    _activeItemChanged = changed;
    _updateState();
  }

  /// 应用远端同步来的脚本并刷新内存列表与 Lua 函数。
  void addOrUpdateScript(Script script) {
    final item = script.toModel();
    final index = _scripts.indexWhere((e) => e.id == item.id);
    if (index < 0) {
      _scripts.add(item);
    } else {
      _scripts[index] = item;
    }
    _scripts.sort(_compareScripts);
    _loadLuaFunc(item);
    final selected = _selectedScript;
    if (selected != null && selected.id == item.id && !_activeItemChanged) {
      _selectedScript = item.copy();
    }
    _updateState();
  }

  /// 处理远端同步删除脚本，刷新选中项并移除 Lua 函数。
  void removeScriptFromSync(int id) {
    final index = _scripts.indexWhere((e) => e.id == id);
    if (index < 0) {
      return;
    }
    _scripts.removeAt(index);
    _rulesExecutor.removeLuaUserFun(scriptLuaHash(id));
    if (_selectedScript?.id == id) {
      _selectedScript = _scripts.isEmpty ? null : _scripts.first.copy();
      _activeItemChanged = false;
    }
    _updateState();
  }
}
