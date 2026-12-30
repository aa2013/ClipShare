import 'package:clipshare/core/database/app_database.dart';
import 'package:clipshare/core/database/app_database_provider.dart';
import 'package:clipshare/core/database/tables/operation_record.dart';
import 'package:clipshare/core/services/transport/message_sync/sync_push_provider.dart';
import 'package:clipshare/shared/enums/history_content_type.dart';
import 'package:clipshare/shared/models/history/module.dart';
import 'package:clipshare/shared/models/history/op_method.dart';
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

/// 构造一条图片历史，[ocrText] 与 [ocrData] 用于验证识别载荷内容。
History _history(int id, {String? ocrText, String? ocrData}) {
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
    ocrText: ocrText,
    ocrData: ocrData,
  );
}

/// 构造指向某条历史某模块的待同步操作记录。
OperationRecord _record(Module module, int historyId) {
  return OperationRecord(
    id: 1,
    uid: 0,
    module: module,
    moduleEn: module.name,
    method: OpMethod.update,
    data: historyId.toString(),
    time: '2026-12-30 10:00:00',
    devId: 'self',
  );
}

void main() {
  late AppDatabase db;
  late ProviderContainer container;

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    container = ProviderContainer(
      overrides: [appDbProvider.overrideWith((ref) async => db)],
    );
    await container.read(appDbProvider.future);
  });

  tearDown(() async {
    container.dispose();
    await db.close();
  });

  test('文字识别载荷必须携带识别文本与布局', () async {
    const layout = '[200,300,[["ab",[[0,0],[100,0],[100,20],[0,20]],[]]]]';
    await db.historyDao.add(_history(1, ocrText: 'ab', ocrData: layout));

    final notifier = container.read(syncPushProvider.notifier);
    final payload = await notifier.buildPayload(_record(Module.historyOcr, 1));
    final data = payload.data['data'] as Map<String, dynamic>;

    // 接收侧只从该载荷读识别结果，置空会让对端永远收不到
    expect(data['ocrText'], 'ab');
    expect(data['ocrData'], layout);
    // 大字段仍应置空以压缩载荷
    expect(data['content'], '');
  });

  test('置顶与来源载荷不带识别结果，以压缩传输量', () async {
    const layout = '[200,300,[]]';
    await db.historyDao.add(_history(2, ocrText: 'ab', ocrData: layout));

    final notifier = container.read(syncPushProvider.notifier);
    for (final module in <Module>[Module.historyTop, Module.historySource]) {
      final payload = await notifier.buildPayload(_record(module, 2));
      final data = payload.data['data'] as Map<String, dynamic>;
      expect(data['ocrText'], isNull, reason: 'module=${module.name}');
      expect(data['ocrData'], isNull, reason: 'module=${module.name}');
    }
  });
}
