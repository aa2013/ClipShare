import 'package:clipshare/core/database/app_database.dart';
import 'package:clipshare/core/database/app_database_provider.dart';
import 'package:clipshare/core/database/dao/app_info_dao.dart';
import 'package:clipshare/core/database/dao/config_dao.dart';
import 'package:clipshare/core/database/dao/device_dao.dart';
import 'package:clipshare/core/database/dao/history_dao.dart';
import 'package:clipshare/core/database/dao/history_tag_dao.dart';
import 'package:clipshare/core/database/dao/operation_record_dao.dart';
import 'package:clipshare/core/database/dao/operation_sync_dao.dart';
import 'package:clipshare/core/database/dao/pending_storage_ack_dao.dart';
import 'package:clipshare/core/database/dao/rule_dao.dart';
import 'package:clipshare/core/database/dao/script_dao.dart';
import 'package:clipshare/core/database/dao/script_module_dao.dart';
import 'package:clipshare/core/database/dao/user_dao.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// [Ref] 的应用数据库快捷访问。
///
/// 数据库实例在启动预加载阶段完成加载，同步 getter 只适用于已初始化后的调用点；
/// 未加载完成的场景使用异步 getter。
extension AppDbRefExtension on Ref {
  /// 已加载完成的数据库实例。
  AppDatabase get appDb => read(appDbProvider).requireValue;

  /// 应用信息表访问器。
  AppInfoDao get appInfoDao => appDb.appInfoDao;

  /// 配置表访问器。
  ConfigDao get configDao => appDb.configDao;

  /// 设备表访问器。
  DeviceDao get deviceDao => appDb.deviceDao;

  /// 历史记录表访问器。
  HistoryDao get historyDao => appDb.historyDao;

  /// 历史标签表访问器。
  HistoryTagDao get historyTagDao => appDb.historyTagDao;

  /// 操作记录表访问器。
  OperationRecordDao get operationRecordDao => appDb.operationRecordDao;

  /// 操作同步表访问器。
  OperationSyncDao get operationSyncDao => appDb.operationSyncDao;

  /// 待存储确认表访问器。
  PendingStorageAckDao get pendingStorageAckDao => appDb.pendingStorageAckDao;

  /// 规则表访问器。
  RuleDao get ruleDao => appDb.ruleDao;

  /// 脚本模块表访问器。
  ScriptModuleDao get scriptModuleDao => appDb.scriptModuleDao;

  /// 脚本表访问器。
  ScriptDao get scriptDao => appDb.scriptDao;

  /// 用户表访问器。
  UserDao get userDao => appDb.userDao;

  /// 等待数据库加载完成后的配置表访问器。
  Future<ConfigDao> get configDaoAsync async {
    final db = await read(appDbProvider.future);
    return db.configDao;
  }
}

/// [WidgetRef] 的应用数据库快捷访问。
extension AppDbWidgetRefExtension on WidgetRef {
  /// 已加载完成的数据库实例。
  AppDatabase get appDb => read(appDbProvider).requireValue;

  /// 应用信息表访问器。
  AppInfoDao get appInfoDao => appDb.appInfoDao;

  /// 配置表访问器。
  ConfigDao get configDao => appDb.configDao;

  /// 设备表访问器。
  DeviceDao get deviceDao => appDb.deviceDao;

  /// 历史记录表访问器。
  HistoryDao get historyDao => appDb.historyDao;

  /// 历史标签表访问器。
  HistoryTagDao get historyTagDao => appDb.historyTagDao;

  /// 操作记录表访问器。
  OperationRecordDao get operationRecordDao => appDb.operationRecordDao;

  /// 操作同步表访问器。
  OperationSyncDao get operationSyncDao => appDb.operationSyncDao;

  /// 待存储确认表访问器。
  PendingStorageAckDao get pendingStorageAckDao => appDb.pendingStorageAckDao;

  /// 规则表访问器。
  RuleDao get ruleDao => appDb.ruleDao;

  /// 脚本模块表访问器。
  ScriptModuleDao get scriptModuleDao => appDb.scriptModuleDao;

  /// 脚本表访问器。
  ScriptDao get scriptDao => appDb.scriptDao;

  /// 用户表访问器。
  UserDao get userDao => appDb.userDao;

  /// 等待数据库加载完成后的配置表访问器。
  Future<ConfigDao> get configDaoAsync async {
    final db = await read(appDbProvider.future);
    return db.configDao;
  }
}
