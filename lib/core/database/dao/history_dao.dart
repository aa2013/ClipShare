import 'package:clipshare/core/database/app_database.dart';
import 'package:clipshare/core/database/app_tables.dart';
import 'package:clipshare/core/database/tables/operation_record.dart';
import 'package:clipshare/core/services/device/local_device_info.dart';
import 'package:clipshare/core/services/transport/message_sync/sync_push_provider.dart';
import 'package:clipshare/shared/models/history/module.dart';
import 'package:clipshare/shared/models/history/op_method.dart';
import 'package:clipshare/shared/models/history/search_filter.dart';
import 'package:clipshare/shared/models/statistics/history_cnt_for_device.dart';
import 'package:clipshare/shared/models/statistics/history_type_cnt.dart';
import 'package:clipshare/shared/utils/snowflake.dart';
import 'package:drift/drift.dart';

part 'history_dao.g.dart';

@DriftAccessor(tables: [Histories, HistoryTags, Devices])
class HistoryDao extends DatabaseAccessor<AppDatabase> with _$HistoryDaoMixin {
  HistoryDao(super.attachedDatabase);

  /// 获取全库最新一条记录
  Future<History?> getLatestHistory() {
    return (select(histories)
          ..orderBy([(tbl) => OrderingTerm.desc(tbl.id)])
          ..limit(1))
        .getSingleOrNull();
  }

  /// 根据条件查询，一次查 100 条，置顶优先，id 降序。
  Future<List<History>> getHistoriesPageByWhere(
    int fromId,
    String content,
    String type,
    List<String> tags,
    List<String> devIds,
    List<String> appIds,
    String startTime,
    String endTime,
    bool onlyNoSync,
    bool onlySynced,
    bool ignoreTop,
  ) {
    final query = select(histories);
    if (fromId > 0) {
      query.where((tbl) => tbl.id.isSmallerThanValue(fromId));
    }
    if (content.isNotEmpty) {
      query.where((tbl) => tbl.content.contains(content) | tbl.ocrText.contains(content));
    }
    if (type.isNotEmpty) {
      query.where((tbl) => tbl.type.equals(type));
    }
    if (startTime.isNotEmpty && endTime.isNotEmpty) {
      query.where(
        (tbl) => tbl.time.isBiggerOrEqualValue('$startTime 00:00:00') & tbl.time.isSmallerOrEqualValue('$endTime 23:59:59.999999'),
      );
    }
    if (devIds.isNotEmpty) {
      query.where((tbl) => tbl.devId.isIn(devIds));
    }
    if (appIds.isNotEmpty) {
      query.where((tbl) => tbl.source.isIn(appIds));
    }
    if (tags.isNotEmpty) {
      final tagQuery = selectOnly(historyTags)
        ..addColumns([historyTags.hisId])
        ..where(historyTags.tagName.isIn(tags));
      query.where((tbl) => tbl.id.isInQuery(tagQuery));
    }
    if (onlyNoSync) {
      query.where((tbl) => tbl.sync.equals(false));
    }
    if (onlySynced) {
      query.where((tbl) => tbl.sync.equals(true));
    }
    query
      ..orderBy([
        if (!ignoreTop) (tbl) => OrderingTerm.desc(tbl.top),
        (tbl) => OrderingTerm.desc(tbl.id),
      ])
      ..limit(historyPageSize);
    return query.get();
  }

  /// 根据搜索过滤器分页查询历史。
  Future<List<History>> getHistoriesPageByFilter(SearchFilter filter, bool ignoreTop, [int fromId = 0]) {
    return getHistoriesPageByWhere(
      fromId,
      filter.content,
      filter.type.value,
      filter.tags.toList(),
      filter.devIds.toList(),
      filter.appIds.toList(),
      filter.startDate,
      filter.endDate,
      filter.onlyNoSync,
      filter.onlySynced,
      ignoreTop,
    );
  }

  /// 根据清理过滤器统计数量。
  Future<int?> count(
    List<String> types,
    List<String> tags,
    List<String> devIds,
    List<String> appIds,
    String startTime,
    String endTime,
    bool saveTop,
  ) async {
    final countExp = countAll();
    final query = selectOnly(histories)..addColumns([countExp]);
    if (startTime.isNotEmpty && endTime.isNotEmpty) {
      query.where(histories.time.isBiggerOrEqualValue('$startTime 00:00:00') & histories.time.isSmallerOrEqualValue('$endTime 23:59:59.999999'));
    }
    if (saveTop) {
      query.where(histories.top.equals(false));
    }
    if (types.isNotEmpty) {
      query.where(histories.type.isIn(types));
    }
    if (devIds.isNotEmpty) {
      query.where(histories.devId.isIn(devIds));
    }
    if (appIds.isNotEmpty) {
      query.where(histories.source.isIn(appIds));
    }
    if (tags.isNotEmpty) {
      final tagQuery = selectOnly(historyTags)
        ..addColumns([historyTags.hisId])
        ..where(historyTags.tagName.isIn(tags));
      query.where(histories.id.isInQuery(tagQuery));
    }
    final row = await query.getSingle();
    return row.read<int>(countExp);
  }

  /// 根据清理过滤器获取历史数据。
  Future<List<History>> getHistoriesWithFileContent(
    List<String> types,
    List<String> tags,
    List<String> devIds,
    List<String> appIds,
    String startTime,
    String endTime,
    bool saveTop,
  ) {
    final query = select(histories);
    if (startTime.isNotEmpty && endTime.isNotEmpty) {
      query.where(
        (tbl) => tbl.time.isBiggerOrEqualValue('$startTime 00:00:00') & tbl.time.isSmallerOrEqualValue('$endTime 23:59:59.999999'),
      );
    }
    if (saveTop) {
      query.where((tbl) => tbl.top.equals(false));
    }
    if (types.isNotEmpty) {
      query.where((tbl) => tbl.type.isIn(types));
    }
    if (devIds.isNotEmpty) {
      query.where((tbl) => tbl.devId.isIn(devIds));
    }
    if (appIds.isNotEmpty) {
      query.where((tbl) => tbl.source.isIn(appIds));
    }
    if (tags.isNotEmpty) {
      final tagQuery = selectOnly(historyTags)
        ..addColumns([historyTags.hisId])
        ..where(historyTags.tagName.isIn(tags));
      query.where((tbl) => tbl.id.isInQuery(tagQuery));
    }
    return query.get();
  }

  /// 根据设备 id 统计数量。
  Future<int> countByDevId(String devId) {
    return count([], [], [devId], [], '', '', false).then((res) => res ?? 0);
  }

  /// 更新历史记录来源。
  Future<int?> updateHistorySource(int id, String source) {
    return (update(histories)..where((tbl) => tbl.id.equals(id))).write(
      HistoriesCompanion(source: Value(source)),
    );
  }

  /// 更新历史记录来源并通知设备。
  Future<bool> updateHistorySourceAndNotify(
    int id,
    String source,
    Snowflake snowflake,
    BaseDeviceInfo baseDeviceInfo,
    SyncPushNotifier syncPushNotifier,
  ) {
    return _updateHistoryColumnAndNotify(
      id,
      HistoriesCompanion(source: Value(source)),
      .historySource,
      .update,
      snowflake,
      baseDeviceInfo,
      syncPushNotifier,
    );
  }

  /// 清除历史记录来源，调用方记得删除未使用的来源信息。
  Future<int?> clearHistorySource(int id) {
    return (update(histories)..where((tbl) => tbl.id.equals(id))).write(
      const HistoriesCompanion(source: Value(null)),
    );
  }

  /// 删除历史记录来源并通知，调用方记得删除未使用的来源信息。
  Future<bool> clearHistorySourceAndNotify(
    int id,
    Snowflake snowflake,
    BaseDeviceInfo baseDeviceInfo,
    SyncPushNotifier syncPushNotifier,
  ) {
    return _updateHistoryColumnAndNotify(
      id,
      const HistoriesCompanion(source: Value(null)),
      .historySource,
      .delete,
      snowflake,
      baseDeviceInfo,
      syncPushNotifier,
    );
  }

  /// 更新历史记录的文字识别结果与布局。
  ///
  /// [ocrData] 为 null 时按「无布局」写入，与 [ocrText] 同步更新，
  /// 避免文本与坐标来自两次不同识别互相错配。
  Future<int?> updateHistoryOcrText(int id, String ocrText, {String? ocrData}) {
    return (update(histories)..where((tbl) => tbl.id.equals(id))).write(
      HistoriesCompanion(ocrText: Value(ocrText), ocrData: Value(ocrData)),
    );
  }

  /// 更新历史记录的文字识别结果与布局并通知设备。
  Future<bool> updateHistoryOcrTextAndNotify(
    int id,
    String ocrText,
    Snowflake snowflake,
    BaseDeviceInfo baseDeviceInfo,
    SyncPushNotifier syncPushNotifier, {
    String? ocrData,
  }) {
    return _updateHistoryColumnAndNotify(
      id,
      HistoriesCompanion(ocrText: Value(ocrText), ocrData: Value(ocrData)),
      .historyOcr,
      .update,
      snowflake,
      baseDeviceInfo,
      syncPushNotifier,
    );
  }

  /// 写入单个字段并通知对端：写库成功后清理该历史下同模块旧操作记录，
  /// 再新建一条操作记录并推送。
  ///
  /// 旧记录只在 [module] 范围内清理，不影响其他模块的待同步记录；
  /// 清理原因是补数按操作记录 id 倒序回放，同模块残留旧记录会让旧值后到覆盖新值。
  Future<bool> _updateHistoryColumnAndNotify(
    int id,
    HistoriesCompanion companion,
    Module module,
    OpMethod method,
    Snowflake snowflake,
    BaseDeviceInfo baseDeviceInfo,
    SyncPushNotifier syncPushNotifier,
  ) async {
    final cnt = await (update(histories)..where((tbl) => tbl.id.equals(id))).write(companion);
    if (cnt <= 0) {
      return false;
    }
    final opRecordDao = attachedDatabase.operationRecordDao;
    await opRecordDao.deleteHistoryModuleRecords(id, module.moduleName);
    final opRecord = newOperationRecord(snowflake, baseDeviceInfo, module, method, id.toString());
    final added = await opRecordDao.add(opRecord);
    if (added <= 0) {
      return false;
    }
    await syncPushNotifier.pushRecord(opRecord);
    return true;
  }

  /// 获取前 100 条历史记录。
  Future<List<History>> getHistoriesTop100([List<String> types = const []]) {
    final query = select(histories);
    if (types.isNotEmpty) {
      query.where((tbl) => tbl.type.isIn(types));
    }
    query
      ..orderBy([
        (tbl) => OrderingTerm.desc(tbl.top),
        (tbl) => OrderingTerm.desc(tbl.id),
      ])
      ..limit(historyPageSize);
    return query.get();
  }

  /// 分页获取 100 条历史记录。
  Future<List<History>> getHistoriesPage(int fromId, List<String> types) {
    final query = select(histories);
    if (fromId > 0) {
      query.where((tbl) => tbl.id.isSmallerThanValue(fromId));
    }
    if (types.isNotEmpty) {
      query.where((tbl) => tbl.type.isIn(types));
    }
    query
      ..orderBy([
        (tbl) => OrderingTerm.desc(tbl.top),
        (tbl) => OrderingTerm.desc(tbl.id),
      ])
      ..limit(historyPageSize);
    return query.get();
  }

  /// 按原始时间线获取 [id] 之后（id 更大、更新）的最近 [limit] 条，返回 id 降序。
  Future<List<History>> getHistoriesNewerThan(int id, int limit) async {
    final query = select(histories)
      ..where((tbl) => tbl.id.isBiggerThanValue(id))
      // 先按 id 升序取最近的记录，再反转为时间线展示顺序。
      ..orderBy([(tbl) => OrderingTerm.asc(tbl.id)])
      ..limit(limit);
    final rows = await query.get();
    return rows.reversed.toList();
  }

  /// 按原始时间线获取 [id] 之前（id 更小、更早）的最近 [limit] 条，返回 id 降序。
  Future<List<History>> getHistoriesOlderThan(int id, int limit) {
    final query = select(histories)
      ..where((tbl) => tbl.id.isSmallerThanValue(id))
      ..orderBy([(tbl) => OrderingTerm.desc(tbl.id)])
      ..limit(limit);
    return query.get();
  }

  /// 置顶或取消置顶某记录。
  Future<int?> setTop(int id, bool top) {
    return (update(histories)..where((tbl) => tbl.id.equals(id))).write(
      HistoriesCompanion(top: Value(top)),
    );
  }

  /// 更新记录同步状态。
  Future<int?> setSync(int id, bool sync) {
    return (update(histories)..where((tbl) => tbl.id.equals(id))).write(
      HistoriesCompanion(sync: Value(sync)),
    );
  }

  /// 添加一条历史记录，按旧雪花 id 主键替换写入。
  Future<int> add(History history) {
    return into(histories).insertOnConflictUpdate(_companion(history));
  }

  /// 根据 id 获取记录。
  Future<History?> getById(int id) {
    return (select(histories)..where((tbl) => tbl.id.equals(id))).getSingleOrNull();
  }

  /// 获取所有图片历史。
  Future<List<History>> getAllImages() {
    return (select(histories)
          ..where((tbl) => tbl.type.equals('Image'))
          ..orderBy([(tbl) => OrderingTerm.desc(tbl.id)]))
        .get();
  }

  /// 更新历史记录完整内容。
  Future<int> updateHistory(History history) {
    return (update(histories)..where((tbl) => tbl.id.equals(history.id))).write(_companion(history));
  }

  /// 删除某条历史记录，调用后记得再移除未使用的剪贴板来源信息。
  Future<int?> deleteHistory(int id) {
    return (delete(histories)..where((tbl) => tbl.id.equals(id))).go();
  }

  /// 根据 id 批量删除历史记录。
  Future<int?> deleteByIds(List<int> ids) {
    if (ids.isEmpty) return Future.value(0);
    return (delete(histories)..where((tbl) => tbl.id.isIn(ids))).go();
  }

  /// 级联删除历史、标签、同步记录，返回被删的操作记录
  Future<List<OperationRecord>> deleteByCascade(int id) async {
    final deletedRecords = <OperationRecord>[];
    await attachedDatabase.transaction(() async {
      final opRecordDao = attachedDatabase.operationRecordDao;
      final historyTagDao = attachedDatabase.historyTagDao;
      final tags = await historyTagDao.getAllByHisId(id);
      final success = ((await historyTagDao.removeAllByHisId(id)) ?? 0) > 0;
      if (success && tags.isNotEmpty) {
        final tagIds = tags.map((item) => item.id).toList();
        for (var tagId in tagIds) {
          deletedRecords.addAll(await opRecordDao.deleteByDataWithCascade(tagId.toString()));
        }
      }
      await deleteHistory(id);
      deletedRecords.addAll(await opRecordDao.deleteByDataWithCascade(id.toString()));
    });
    return deletedRecords;
  }

  /// 查询历史记录中的不同类型数量，月份聚合依赖 SQLite strftime。
  Future<List<HistoryTypeCnt>> getHistoryTypeCnt(String startMonth, String endMonth) async {
    final result = await customSelect(
      """
      select type, count(1) cnt, strftime('%Y-%m', time) as month
      from History
      where strftime('%Y-%m', time) between ?1 and ?2
      group by strftime('%Y-%m', time), type
      order by strftime('%Y-%m', time)
      """,
      variables: [
        Variable.withString(startMonth),
        Variable.withString(endMonth),
      ],
      readsFrom: {histories},
    ).get();
    return result
        .map(
          (item) => HistoryTypeCnt(
            cnt: item.read<int>('cnt'),
            type: item.read<String>('type'),
            date: item.read<String>('month'),
          ),
        )
        .toList();
  }

  /// 查询历史记录中不同设备的历史数量，月份聚合依赖 SQLite strftime。
  Future<List<HistoryCntForDevice>> getHistoryCntForDevice(
    String startMonth,
    String endMonth,
    LocalDeviceInfo localDevice,
  ) async {
    final result = await customSelect(
      """
      select
        devId,
        (select ifnull(nullif(customName, ''), devName) from Device where guid = devId) as devName,
        count(*) as cnt,
        strftime('%Y-%m', time) as month
      from history
      where strftime('%Y-%m', time) between ?1 and ?2
      group by strftime('%Y-%m', time), devId
      order by strftime('%Y-%m', time)
      """,
      variables: [
        Variable.withString(startMonth),
        Variable.withString(endMonth),
      ],
      readsFrom: {histories, devices},
    ).get();
    final selfId = localDevice.baseDeviceInfo.guid;
    final selfName = localDevice.localName;
    var unknown = 0;
    return result.map((item) {
      final devName = item.data['devName']?.toString() ?? 'Unknown${++unknown}';
      final devId = item.read<String>('devId');
      return HistoryCntForDevice(
        cnt: item.read<int>('cnt'),
        devId: devId,
        devName: devId == selfId ? selfName : devName,
        month: item.read<String>('month'),
      );
    }).toList();
  }

  /// 将历史领域对象转换为 Drift 写入对象，显式保留旧雪花 id。
  HistoriesCompanion _companion(History history) {
    return HistoriesCompanion.insert(
      id: Value(history.id),
      uid: history.uid,
      time: history.time,
      content: history.content,
      extracted: Value(history.extracted),
      type: history.type,
      devId: history.devId,
      top: history.top,
      sync: history.sync,
      size: history.size,
      updateTime: Value(history.updateTime),
      source: Value(history.source),
      ocrText: Value(history.ocrText),
      ocrData: Value(history.ocrData),
    );
  }
}
