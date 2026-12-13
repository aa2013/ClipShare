import 'package:clipshare/core/database/app_database.dart';
import 'package:clipshare/shared/models/history/search_filter.dart';
import 'package:drift/drift.dart' show DatabaseConnection, Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

/// 写入一条历史记录，[sync] 控制同步状态。
Future<void> _insertHistory(AppDatabase db, int id, {required bool sync}) {
  return db.into(db.histories).insert(
    HistoriesCompanion.insert(
      id: Value(id),
      uid: 0,
      time: '2026-01-01 10:00:0$id',
      content: 'content $id',
      type: 'Text',
      devId: 'd1',
      top: false,
      sync: sync,
      size: 1,
    ),
  );
}

void main() {
  late AppDatabase db;

  setUp(() async {
    db = AppDatabase(DatabaseConnection(NativeDatabase.memory()));
    await _insertHistory(db, 1, sync: true);
    await _insertHistory(db, 2, sync: false);
  });

  tearDown(() => db.close());

  test('仅未同步只返回未同步记录', () async {
    final list = await db.historyDao.getHistoriesPageByFilter(
      SearchFilter(onlyNoSync: true),
      false,
    );
    expect(list.map((item) => item.id), [2]);
  });

  test('仅已同步只返回已同步记录', () async {
    final list = await db.historyDao.getHistoriesPageByFilter(
      SearchFilter(onlySynced: true),
      false,
    );
    expect(list.map((item) => item.id), [1]);
  });

  test('同步状态都未设置时返回全部记录', () async {
    final list = await db.historyDao.getHistoriesPageByFilter(
      SearchFilter(),
      false,
    );
    expect(list.map((item) => item.id), [2, 1]);
  });
}
