import 'dart:async';

import 'package:clipshare/core/database/dao/script_module_dao.dart';
import 'package:clipshare/core/extensions/ref_extension.dart';
import 'package:clipshare/core/services/operation_record/operation_record_cleanup_provider.dart';
import 'package:clipshare/core/services/rules/rules_provider.dart';
import 'package:clipshare/core/services/transport/message_sync/message_sync_event.dart';
import 'package:clipshare/core/services/transport/message_sync/message_sync_provider.dart';
import 'package:clipshare/shared/utils/log.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'script_module_sync_provider.g.dart';

/// 脚本模块同步处理器。
@Riverpod(keepAlive: true)
class ScriptModuleSyncNotifier extends _$ScriptModuleSyncNotifier {
  static const tag = 'ScriptModuleSyncNotifier';

  MessageSyncNotifier get _syncNotifier => ref.read(messageSyncProvider.notifier);

  ScriptModuleDao get _scriptModuleDao => ref.scriptModuleDao;

  RulesExecutorNotifier get _rulesExecutor => ref.read(rulesExecutorProvider.notifier);

  OperationRecordCleanup get _opRecordCleanup => ref.read(operationRecordCleanupProvider.notifier);

  @override
  void build() {
    unawaited(_listenSyncEvents());
  }

  /// 监听脚本模块同步事件并上报处理结果；非存储来源应用成功后回传确认。
  Future<void> _listenSyncEvents() async {
    await for (final event in _syncNotifier.syncEvents) {
      if (event is! ScriptModuleSyncEvent) {
        continue;
      }
      var success = false;
      try {
        success = await _apply(event);
      } catch (err, stack) {
        logger.error(tag, err, stack);
      }
      _syncNotifier.completeSync(event, success);
    }
  }

  /// 处理脚本模块同步事件；应用远端变更后按模块名清理本地旧操作记录。
  Future<bool> _apply(ScriptModuleSyncEvent event) async {
    final module = event.scriptModule;
    switch (event.method) {
      case .add:
      case .update:
        final local = await _scriptModuleDao.getByName(module.moduleName);
        if (local != null && local.version >= module.version) {
          //本地版本比同步过来的新，强制忽略避免后续无意义补推
          return true;
        }
        final success = local == null
            ? await _scriptModuleDao.addModule(module) > 0
            : await _scriptModuleDao.updateModule(module) > 0;
        if (success) {
          await _opRecordCleanup.deleteByDataWithCascade(module.moduleName);
          _rulesExecutor.addOrUpdateRuleLib(module);
        }
        return success;
      case .delete:
        final local = await _scriptModuleDao.getByName(module.moduleName);
        if (local == null) {
          return true;
        }
        final success = (await _scriptModuleDao.remove(module.moduleName) ?? 0) > 0;
        if (success) {
          await _opRecordCleanup.deleteByDataWithCascade(module.moduleName);
          _rulesExecutor.removeScriptModule(module.moduleName);
        }
        return success;
      case .unknown:
        return false;
    }
  }
}
