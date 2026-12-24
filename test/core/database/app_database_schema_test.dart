import 'package:clipshare/core/database/app_database.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('全部可查询名称包含业务表并在末尾包含视图', () async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);

    final names = db.allTableAndViewNames;

    expect(names, containsAll(['History', 'HistoryTag', 'Script', 'ScriptModule']));
    expect(names.where((name) => name == 'VHistoryTagHold'), hasLength(1));
    expect(names.last, 'VHistoryTagHold');
    expect(names.toSet().length, names.length);
  });
}
