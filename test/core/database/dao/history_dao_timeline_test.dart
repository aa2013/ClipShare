import 'package:clipshare/core/database/app_database.dart';
import 'package:drift/drift.dart' show DatabaseConnection, Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

/// 写入一条指定 id 与置顶状态的历史记录，用于验证原始时间线排序。
Future<void> _insertHistory(AppDatabase db, int id, {bool top = false}) {
  return db.into(db.histories).insert(
    HistoriesCompanion.insert(
      id: Value(id),
      uid: 0,
      time: '2026-01-01 10:00:00',
      content: 'content $id',
      type: 'Text',
      devId: 'd1',
      top: top,
      sync: true,
      size: 1,
    ),
  );
}

void main() {
  late AppDatabase db;

  setUp(() async {
    db = AppDatabase(DatabaseConnection(NativeDatabase.memory()));
    for (var id = 1; id <= 120; id++) {
      await _insertHistory(db, id, top: id == 110 || id == 55 || id == 5);
    }
  });

  tearDown(() => db.close());

  test('更新方向返回最近的 50 条并保持 id 降序，不受置顶影响', () async {
    final list = await db.historyDao.getHistoriesNewerThan(60, 50);

    expect(list.length, 50);
    expect(list.first.id, 110);
    expect(list.last.id, 61);
    expect(list.any((item) => item.top), isTrue);
    for (var i = 1; i < list.length; i++) {
      expect(list[i - 1].id, greaterThan(list[i].id));
    }
  });

  test('更早方向返回最近的 50 条并保持 id 降序，不受置顶影响', () async {
    final list = await db.historyDao.getHistoriesOlderThan(60, 50);

    expect(list.length, 50);
    expect(list.first.id, 59);
    expect(list.last.id, 10);
    expect(list.any((item) => item.top), isTrue);
    for (var i = 1; i < list.length; i++) {
      expect(list[i - 1].id, greaterThan(list[i].id));
    }
  });

  test('边界记录按数量截断', () async {
    final newer = await db.historyDao.getHistoriesNewerThan(110, 50);
    final older = await db.historyDao.getHistoriesOlderThan(10, 50);

    expect(newer.map((item) => item.id), [120, 119, 118, 117, 116, 115, 114, 113, 112, 111]);
    expect(older.map((item) => item.id), [9, 8, 7, 6, 5, 4, 3, 2, 1]);
  });
}
