import 'package:clipshare/core/database/app_database.dart';

extension AppDatabaseExt on AppDatabase {
  Future<List<Map<String, Object?>>> rawQuery(String sql) {
    return executor.runSelect(sql, const []);
  }
}
