import 'dart:async';

import 'package:clipshare/core/database/dao/script_dao.dart';
import 'package:clipshare/core/extensions/ref_extension.dart';
import 'package:clipshare/core/services/script/script_provider.dart';
import 'package:clipshare/core/services/transport/message_sync/message_sync_event.dart';
import 'package:clipshare/core/services/transport/message_sync/message_sync_provider.dart';
import 'package:clipshare/shared/utils/log.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'script_sync_provider.g.dart';

/// 自定义脚本同步处理器。
@Riverpod(keepAlive: true)
class ScriptSyncNotifier extends _$ScriptSyncNotifier {
  static const tag = 'ScriptSyncNotifier';

  MessageSyncNotifier get _syncNotifier => ref.read(messageSyncProvider.notifier);

  ScriptDao get _scriptDao => ref.scriptDao;

  ScriptsNotifier get _scripts => ref.read(scriptsProvider.notifier);

  @override
  void build() {
    unawaited(_listenSyncEvents());
  }

  /// 监听脚本同步事件并上报处理结果；非存储来源应用成功后回传确认。
  Future<void> _listenSyncEvents() async {
    await ref.read(scriptsProvider.future);
    await for (final event in _syncNotifier.syncEvents) {
      if (event is! ScriptSyncEvent) {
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

  /// 处理脚本同步事件，按版本号避免旧数据覆盖新数据。
  Future<bool> _apply(ScriptSyncEvent event) async {
    final script = event.script;
    switch (event.method) {
      case .add:
      case .update:
        final local = await _scriptDao.getById(script.id);
        if (local != null && local.version >= script.version) {
          return true;
        }
        final success = local == null
            ? await _scriptDao.addScript(script) > 0
            : await _scriptDao.updateScript(script) > 0;
        if (success) {
          _scripts.addOrUpdateScript(script);
        }
        return success;
      case .delete:
        final local = await _scriptDao.getById(script.id);
        if (local == null) {
          return true;
        }
        final success = (await _scriptDao.remove(script.id) ?? 0) > 0;
        if (success) {
          _scripts.removeScriptFromSync(script.id);
        }
        return success;
      case .unknown:
        return false;
    }
  }
}
