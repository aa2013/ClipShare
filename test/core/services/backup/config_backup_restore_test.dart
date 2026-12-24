import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:clipshare/core/database/app_database.dart';
import 'package:clipshare/core/services/backup/backup_version_info.dart';
import 'package:clipshare/core/services/backup/handlers/config_backup_handler.dart';
import 'package:clipshare/core/services/backup/restore_progress_tracker.dart';
import 'package:clipshare/shared/utils/parallerl_task.dart';
import 'package:clipshare/shared/utils/snowflake.dart';
import 'package:clipshare/shared/widgets/loading/loading.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:msgpack_dart/msgpack_dart.dart' as m2;

void main() {
  const version = BackupVersionInfo(1, 100, 'dev', 'dev-1');
  late AppDatabase db;
  late ConfigBackupHandler handler;
  late Directory tempDir;

  Uint8List encodeConfig(String key, String value) {
    return Uint8List.fromList(m2.serialize(Config(key: key, value: value, uid: 0).toJson()));
  }

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    handler = ConfigBackupHandler(db, Snowflake(1));
    tempDir = await Directory.systemTemp.createTemp('clipshare-config-restore-');
  });

  tearDown(() async {
    await db.close();
    if (await tempDir.exists()) {
      await tempDir.delete(recursive: true);
    }
  });

  test('旧 showMoreItemsInRow 映射为 historyGrid 并保留布尔值', () async {
    for (final value in ['true', 'false']) {
      final target = value == 'true';
      await db.configDao.addOrUpdate(.historyGrid, (!target).toString());
      final rid = await handler.restore(
        encodeConfig('showMoreItemsInRow', value),
        version,
        tempDir,
        CancelToken.none,
        (_) {},
      );
      expect(rid, isNotNull);
      await Future<void>.delayed(const Duration(milliseconds: 20));
      expect(await db.configDao.getConfigByKey(.historyGrid, !target), target);
      expect(await db.configDao.getConfig('showMoreItemsInRow'), isNull);
    }
  });

  test('已丢弃与未知旧配置 key 直接忽略且不返回跟踪 rid', () async {
    for (final key in ['sourceRecordViaDumpsys', 'stopListeningOnScreenClosed', 'removedUnknownKey']) {
      final rid = await handler.restore(
        encodeConfig(key, 'true'),
        version,
        tempDir,
        CancelToken.none,
        (_) => fail('被忽略的配置不应触发写库回调'),
      );
      expect(rid, isNull);
    }
    expect(await db.configDao.getAllConfigs(), isEmpty);
  });

  test('取消后 scheduleRestoreWrite 跳过写库但仍回调 onDone，恢复不会挂起', () async {
    final cancelSource = CancelTokenSource();
    final controller = LoadingProgressController();
    final tracker = RestoreProgressTracker(controller);
    final doneIds = <int>[];

    cancelSource.cancel();
    final rids = <int?>[];
    for (var i = 0; i < 3; i++) {
      rids.add(
        await handler.restore(
          encodeConfig('historyGrid', 'true'),
          version,
          tempDir,
          cancelSource.token,
          (rid) {
            doneIds.add(rid);
            tracker.onDone(rid);
          },
        ),
      );
    }
    for (final rid in rids) {
      if (rid != null) {
        tracker.register(rid);
      }
    }
    tracker.finishScheduling();

    await tracker.done.timeout(const Duration(seconds: 2));
    expect(doneIds, hasLength(3));
    expect(doneIds.toSet(), hasLength(3));
    expect(await db.configDao.getAllConfigs(), isEmpty);
  });

  test('RestoreProgressTracker 处理回调早于登记与空批次', () async {
    final earlyController = LoadingProgressController();
    final earlyTracker = RestoreProgressTracker(earlyController);
    earlyTracker.onDone(10);
    earlyTracker.finishScheduling();
    await earlyTracker.done.timeout(const Duration(seconds: 1));
    expect(earlyController.total, 0);
    expect(earlyController.value, 1);

    final emptyController = LoadingProgressController();
    final emptyTracker = RestoreProgressTracker(emptyController);
    emptyTracker.finishScheduling();
    await emptyTracker.done.timeout(const Duration(seconds: 1));

    final orderController = LoadingProgressController();
    final orderTracker = RestoreProgressTracker(orderController);
    orderTracker.register(1);
    orderTracker.register(2);
    orderTracker.finishScheduling();
    orderTracker.onDone(1);
    var completed = false;
    unawaited(orderTracker.done.then((_) => completed = true));
    await Future<void>.delayed(Duration.zero);
    expect(completed, isFalse);
    orderTracker.onDone(2);
    await orderTracker.done;
    expect(orderController.total, 2);
    expect(orderController.value, 2);
  });
}
