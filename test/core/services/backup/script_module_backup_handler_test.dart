import 'dart:async';
import 'dart:io';

import 'package:clipshare/core/database/app_database.dart';
import 'package:clipshare/core/database/tables/script_module.dart';
import 'package:clipshare/core/services/backup/backup_version_info.dart';
import 'package:clipshare/core/services/backup/handlers/script_module_backup_handler.dart';
import 'package:clipshare/shared/enums/rule/rule_script_language.dart';
import 'package:clipshare/shared/utils/parallerl_task.dart';
import 'package:clipshare/shared/utils/snowflake.dart';
import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:msgpack_dart/msgpack_dart.dart' as m2;

void main() {
  setUpAll(() {
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  });

  test('脚本模块备份载荷包含 isNewData 并可恢复到新数据库', () async {
    final sourceDb = AppDatabase(NativeDatabase.memory());
    final targetDb = AppDatabase(NativeDatabase.memory());
    final tempDir = await Directory.systemTemp.createTemp(
      'clipshare_script_module_backup_',
    );
    addTearDown(() async {
      await sourceDb.close();
      await targetDb.close();
      if (tempDir.existsSync()) {
        await tempDir.delete(recursive: true);
      }
    });

    const module = ScriptModule(
      moduleName: 'utils',
      displayName: 'Utils',
      language: RuleScriptLanguage.lua,
      source: 'return {}',
      version: 3,
    );
    await sourceDb.scriptModuleDao.addModule(module);

    final sourceHandler = ScriptModuleBackupHandler(sourceDb, Snowflake(1));
    final packets = await sourceHandler.loadData(tempDir).toList();
    expect(packets, hasLength(1));
    final payload = (m2.deserialize(packets.single) as Map).cast<String, dynamic>();
    expect(payload['isNewData'], isA<bool>());
    expect(payload['isNewData'], isFalse);

    final restored = Completer<int>();
    final targetHandler = ScriptModuleBackupHandler(targetDb, Snowflake(2));
    final rid = await targetHandler.restore(
      packets.single,
      const BackupVersionInfo(11, 1, 'test', 'test-dev'),
      tempDir,
      CancelTokenSource().token,
      restored.complete,
    );
    expect(await restored.future, rid);

    final row = await targetDb.scriptModuleDao.getByName(module.moduleName);
    expect(row, isNotNull);
    expect(row!.displayName, module.displayName);
    expect(row.language, module.language);
    expect(row.source, module.source);
    expect(row.version, module.version);
  });

  test('旧格式脚本模块载荷缺少 isNewData 时按未新建状态解析', () {
    final legacy = {
      'moduleName': 'utils',
      'displayName': 'Utils',
      'language': RuleScriptLanguage.lua.name,
      'source': 'return {}',
      'version': 1,
    };
    final module = scriptModuleFromJson(legacy);
    expect(module.isNewData, isFalse);
  });
}
