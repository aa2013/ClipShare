import 'dart:io';
import 'dart:typed_data';

import 'package:clipshare/core/database/app_database.dart';
import 'package:clipshare/core/database/dao/config_dao.dart';
import 'package:clipshare/core/services/backup/backup_type.dart';
import 'package:clipshare/core/services/backup/backup_version_info.dart';
import 'package:clipshare/core/services/backup/base_backup_handler.dart';
import 'package:clipshare/shared/enums/config_key.dart';
import 'package:clipshare/shared/utils/log.dart';
import 'package:clipshare/shared/utils/parallerl_task.dart';
import 'package:clipshare/shared/utils/snowflake.dart';
import 'package:msgpack_dart/msgpack_dart.dart' as m2;

/// 配置信息备份处理器
class ConfigBackupHandler with BaseBackupHandler {
  static const tag = 'ConfigBackupHandler';

  final AppDatabase _db;
  final Snowflake _snowflake;

  ConfigBackupHandler(this._db, this._snowflake);

  /// 仍保留语义但更名后的旧配置 key 到当前配置 key 的映射。
  static const _legacyKeyMapping = <String, ConfigKey>{
    'showMoreItemsInRow': ConfigKey.historyGrid,
  };

  /// 对应功能已丢弃的旧配置 key，恢复时直接忽略。
  static const _discardedLegacyKeys = <String>{
    'sourceRecordViaDumpsys',
    'stopListeningOnScreenClosed',
  };

  static final _currentKeyByName = ConfigKey.values.asNameMap();

  ConfigDao get _configDao => _db.configDao;

  @override
  final BackupType backupType = .config;

  @override
  Stream<Uint8List> loadData(Directory tempDir) async* {
    final configs = await _configDao.getAllConfigs();
    for (var config in configs) {
      yield m2.serialize(config.toJson());
    }
  }

  @override
  Future<int?> restore(Uint8List bytes, BackupVersionInfo version, Directory tempDir, CancelToken cancelToken, OnRestoreDone onDone) async {
    final map = m2.deserialize(bytes) as Map<dynamic, dynamic>;
    final config = Config.fromJson(map.cast<String, dynamic>());
    try {
      if (_discardedLegacyKeys.contains(config.key)) {
        return null;
      }
      final key = _legacyKeyMapping[config.key] ?? _currentKeyByName[config.key];
      if (key == null) {
        logger.warn(tag, 'skip unrecognized config key in backup: ${config.key}');
        return null;
      }
      final rid = _snowflake.nextId();
      scheduleRestoreWrite(() => _configDao.addOrUpdate(key, config.value), cancelToken, rid, onDone);
      return rid;
    } catch (err, stack) {
      logger.error(tag, err, stack);
      return null;
    }
  }
}
