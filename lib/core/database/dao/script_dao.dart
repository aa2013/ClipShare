import 'package:clipshare/core/database/app_database.dart';
import 'package:clipshare/core/database/app_tables.dart';
import 'package:drift/drift.dart';

part 'script_dao.g.dart';

@DriftAccessor(tables: [Scripts])
class ScriptDao extends DatabaseAccessor<AppDatabase> with _$ScriptDaoMixin {
  ScriptDao(super.attachedDatabase);

  /// 添加或替换单条脚本。
  Future<int> addScript(Script script) {
    return into(scripts).insertOnConflictUpdate(script);
  }

  /// 更新单条脚本。
  Future<int> updateScript(Script script) {
    return (update(scripts)..where((tbl) => tbl.id.equals(script.id))).write(
      ScriptsCompanion(
        name: Value(script.name),
        description: Value(script.description),
        supportedTypes: Value(script.supportedTypes),
        scriptContent: Value(script.scriptContent),
        enabled: Value(script.enabled),
        order: Value(script.order),
        version: Value(script.version),
      ),
    );
  }

  /// 按 id 删除脚本。
  Future<int?> remove(int id) {
    return (delete(scripts)..where((tbl) => tbl.id.equals(id))).go();
  }

  /// 按 id 查询脚本。
  Future<Script?> getById(int id) {
    return (select(scripts)..where((tbl) => tbl.id.equals(id))).getSingleOrNull();
  }

  /// 按排序字段读取全部脚本。
  Future<List<Script>> getAll() {
    return (select(scripts)..orderBy([
          (tbl) => OrderingTerm.asc(tbl.order),
          (tbl) => OrderingTerm.asc(tbl.id),
        ]))
        .get();
  }

  /// 统计脚本数量。
  Future<int> count() async {
    final countExp = countAll();
    final row = await (selectOnly(scripts)..addColumns([countExp])).getSingle();
    return row.read(countExp) ?? 0;
  }
}
