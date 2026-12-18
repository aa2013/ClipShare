import 'dart:async';
import 'dart:io';

import 'package:clipshare/core/database/app_database.dart';
import 'package:clipshare/core/services/backup/backup_type.dart';
import 'package:clipshare/core/services/backup/backup_version_info.dart';
import 'package:clipshare/core/services/backup/handlers/script_backup_handler.dart';
import 'package:clipshare/l10n/gen/app_localizations_en.dart';
import 'package:clipshare/l10n/l10n_global.dart';
import 'package:clipshare/shared/utils/parallerl_task.dart';
import 'package:clipshare/shared/utils/snowflake.dart';
import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  setUpAll(() {
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  });

  setUp(() {
    l10n = AppLocalizationsEn();
  });

  test('脚本备份类型使用独立文件名与脚本文案', () {
    expect(BackupType.script.filename, 'script.bin');
    expect(BackupType.script.label, l10n.scripts);
  });

  test('脚本备份可导出并恢复到新数据库', () async {
    final sourceDb = AppDatabase(NativeDatabase.memory());
    final targetDb = AppDatabase(NativeDatabase.memory());
    final tempDir = await Directory.systemTemp.createTemp(
      'clipshare_script_backup_',
    );
    addTearDown(() async {
      await sourceDb.close();
      await targetDb.close();
      if (tempDir.existsSync()) {
        await tempDir.delete(recursive: true);
      }
    });

    const script = Script(
      id: 1001,
      name: 'trim',
      description: 'remove spaces',
      supportedTypes: 'Text,Sms',
      scriptContent: 'return { content = params.content }',
      enabled: true,
      order: 2,
      version: 123,
    );
    await sourceDb.scriptDao.addScript(script);

    final sourceHandler = ScriptBackupHandler(sourceDb, Snowflake(1));
    final packets = await sourceHandler.loadData(tempDir).toList();
    expect(packets, hasLength(1));

    final restored = Completer<int>();
    final targetHandler = ScriptBackupHandler(targetDb, Snowflake(2));
    final rid = await targetHandler.restore(
      packets.single,
      const BackupVersionInfo(11, 1, 'test', 'test-dev'),
      tempDir,
      CancelTokenSource().token,
      restored.complete,
    );
    expect(rid, isNotNull);
    expect(await restored.future, rid);

    final rows = await targetDb.scriptDao.getAll();
    expect(rows, hasLength(1));
    final row = rows.single;
    expect(row.id, script.id);
    expect(row.name, script.name);
    expect(row.description, script.description);
    expect(row.supportedTypes, script.supportedTypes);
    expect(row.scriptContent, script.scriptContent);
    expect(row.enabled, isTrue);
    expect(row.order, script.order);
    expect(row.version, script.version);
  });
}
