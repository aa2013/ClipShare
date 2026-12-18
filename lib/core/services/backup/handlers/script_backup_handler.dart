import 'dart:io';
import 'dart:typed_data';

import 'package:clipshare/core/database/app_database.dart';
import 'package:clipshare/core/database/dao/script_dao.dart';
import 'package:clipshare/core/database/tables/script.dart';
import 'package:clipshare/core/extensions/database_extension.dart';
import 'package:clipshare/core/services/backup/backup_type.dart';
import 'package:clipshare/core/services/backup/backup_version_info.dart';
import 'package:clipshare/core/services/backup/base_backup_handler.dart';
import 'package:clipshare/shared/utils/parallerl_task.dart';
import 'package:clipshare/shared/utils/snowflake.dart';
import 'package:msgpack_dart/msgpack_dart.dart' as m2;

/// 自定义脚本备份处理器。
class ScriptBackupHandler with BaseBackupHandler {
  final AppDatabase _db;
  final Snowflake _snowflake;

  ScriptBackupHandler(this._db, this._snowflake);

  ScriptDao get _scriptDao => _db.scriptDao;

  @override
  final BackupType backupType = .script;

  @override
  Stream<Uint8List> loadData(Directory tempDir) async* {
    final scripts = await _scriptDao.getAll();
    for (final script in scripts) {
      yield m2.serialize(scriptToSyncPayload(script));
    }
  }

  @override
  Future<int> restore(
    Uint8List bytes,
    BackupVersionInfo version,
    Directory tempDir,
    CancelToken cancelToken,
    OnRestoreDone onDone,
  ) async {
    final map = m2.deserialize(bytes) as Map<dynamic, dynamic>;
    final script = scriptFromSyncJson(map.cast<String, dynamic>());
    final rid = _snowflake.nextId();
    _db.execSequentially(() {
      if (cancelToken.isCanceled) {
        return Future.value();
      }
      return _scriptDao.addScript(script).whenComplete(() => onDone(rid));
    });
    return rid;
  }
}
