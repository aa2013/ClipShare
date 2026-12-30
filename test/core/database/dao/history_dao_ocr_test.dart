import 'package:clipshare/core/database/app_database.dart';
import 'package:clipshare/core/database/tables/operation_record.dart';
import 'package:clipshare/core/services/device/local_device_info.dart';
import 'package:clipshare/shared/enums/history_content_type.dart';
import 'package:clipshare/shared/extensions/platform_extension.dart';
import 'package:clipshare/shared/models/history/module.dart';
import 'package:clipshare/shared/models/history/op_method.dart';
import 'package:clipshare/shared/utils/snowflake.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/history_notifier_fakes.dart';

History _history(int id) {
  return History(
    id: id,
    uid: 0,
    time: '2026-12-30 10:00:00',
    content: '/tmp/a.png',
    type: HistoryContentType.image.value,
    devId: 'self',
    top: false,
    sync: false,
    size: 10,
  );
}

void main() {
  late AppDatabase db;
  late FakeSyncPushNotifier syncPush;
  late Snowflake snowflake;
  final self = BaseDeviceInfo(guid: 'self', name: 'self', type: PlatformType.windows);

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    syncPush = FakeSyncPushNotifier();
    snowflake = Snowflake(1);
    await db.historyDao.add(_history(1));
  });

  tearDown(() async {
    await db.close();
  });

  test('写入识别结果并登记一条 historyOcr 操作记录后推送', () async {
    final success = await db.historyDao.updateHistoryOcrTextAndNotify(1, '识别文本', snowflake, self, syncPush);
    expect(success, isTrue);
    expect((await db.historyDao.getById(1))?.ocrText, '识别文本');
    expect(syncPush.pushed, hasLength(1));
    expect(syncPush.pushed.single.module, Module.historyOcr);
    expect(syncPush.pushed.single.method, OpMethod.update);
    expect(syncPush.pushed.single.data, '1');
  });

  test('重复写入时只保留同模块最新记录，不影响其他模块待同步记录', () async {
    // 先产生一条来源变更记录，模拟同一历史不同模块的待同步操作
    await db.historyDao.updateHistorySourceAndNotify(1, 'app', snowflake, self, syncPush);
    await db.historyDao.updateHistoryOcrTextAndNotify(1, 'first', snowflake, self, syncPush);
    await db.historyDao.updateHistoryOcrTextAndNotify(1, 'second', snowflake, self, syncPush);

    final records = await db.select(db.operationRecords).get();
    final ocrRecords = records.where((r) => r.module == Module.historyOcr).toList();
    final sourceRecords = records.where((r) => r.module == Module.historySource).toList();
    expect(ocrRecords, hasLength(1));
    expect(sourceRecords, hasLength(1));
    expect((await db.historyDao.getById(1))?.ocrText, 'second');
  });

  test('记录不存在时不写库也不产生操作记录', () async {
    final success = await db.historyDao.updateHistoryOcrTextAndNotify(99, 'text', snowflake, self, syncPush);
    expect(success, isFalse);
    expect(await db.select(db.operationRecords).get(), isEmpty);
    expect(syncPush.pushed, isEmpty);
  });

  test('内容搜索同时匹配正文与识别结果', () async {
    await db.historyDao.updateHistoryOcrText(1, '发票金额');
    await db.historyDao.add(_history(2));

    final byOcr = await db.historyDao.getHistoriesPageByWhere(0, '发票', '', [], [], [], '', '', false, false, false);
    expect(byOcr.map((item) => item.id), [1]);

    final byContent = await db.historyDao.getHistoriesPageByWhere(0, 'a.png', '', [], [], [], '', '', false, false, false);
    expect(byContent.map((item) => item.id).toSet(), {1, 2});
  });

  test('整行更新保留识别结果列', () async {
    await db.historyDao.updateHistoryOcrText(1, 'keep me');
    final row = await db.historyDao.getById(1);
    await db.historyDao.updateHistory(row!.copyWith(content: '/tmp/b.png'));
    expect((await db.historyDao.getById(1))?.ocrText, 'keep me');
  });

  test('newOperationRecord 的 moduleEn 与模块枚举名一致', () {
    final record = newOperationRecord(snowflake, self, Module.historyOcr, OpMethod.update, 1);
    expect(record.moduleEn, 'historyOcr');
  });
}
