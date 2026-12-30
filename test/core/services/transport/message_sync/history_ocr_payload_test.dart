import 'package:clipshare/core/services/device/local_device_info.dart';
import 'package:clipshare/core/services/transport/message_sync/message_sync_event.dart';
import 'package:clipshare/core/services/transport/message_sync/parser/history_sync_payload_parser.dart';
import 'package:clipshare/core/services/transport/message_sync/parser/sync_payload_context.dart';
import 'package:clipshare/shared/enums/sync_source.dart';
import 'package:clipshare/shared/extensions/platform_extension.dart';
import 'package:clipshare/shared/models/history/module.dart';
import 'package:clipshare/shared/models/history/op_method.dart';
import 'package:flutter_test/flutter_test.dart';

/// 构造文字识别同步载荷的解析上下文。
SyncPayloadContext _context(
  Map<String, dynamic> data, {
  OpMethod method = OpMethod.update,
}) {
  return SyncPayloadContext(
    sender: BaseDeviceInfo(guid: 'sender', name: 'sender', type: PlatformType.windows),
    method: method,
    opId: 1,
    time: '2026-12-30 10:00:00',
    source: SyncSource.direct,
    data: data,
  );
}

void main() {
  test('文字识别载荷解析为只含记录 id 与识别文本的事件', () {
    final event = parseHistoryOcrSyncPayload(_context({'id': 12, 'ocrText': '识别结果', 'content': 'ignored'}));
    expect(event, isA<HistoryOcrSyncEvent>());
    final ocrEvent = event as HistoryOcrSyncEvent;
    expect(ocrEvent.historyId, 12);
    expect(ocrEvent.ocrText, '识别结果');
    expect(ocrEvent.module, Module.historyOcr);
  });

  test('文字识别载荷携带布局时一并解析，布局缺失不影响文本', () {
    const layout = '[200,300,[["ab",[[0,0],[200,0],[200,50],[0,50]],[]]]]';
    final withLayout = parseHistoryOcrSyncPayload(
      _context({'id': 12, 'ocrText': 'ab', 'ocrData': layout}),
    )! as HistoryOcrSyncEvent;
    expect(withLayout.ocrText, 'ab');
    expect(withLayout.ocrData, layout);

    // 布局类型非法只丢布局，识别文本仍要能同步过去
    final badLayout = parseHistoryOcrSyncPayload(
      _context({'id': 12, 'ocrText': 'ab', 'ocrData': 3}),
    )! as HistoryOcrSyncEvent;
    expect(badLayout.ocrText, 'ab');
    expect(badLayout.ocrData, isNull);

    final emptyLayout = parseHistoryOcrSyncPayload(
      _context({'id': 12, 'ocrText': 'ab', 'ocrData': ''}),
    )! as HistoryOcrSyncEvent;
    expect(emptyLayout.ocrData, isNull);
  });

  test('缺少记录 id 或识别文本类型非法时解析失败', () {
    expect(parseHistoryOcrSyncPayload(_context({'ocrText': 'x'})), isNull);
    expect(parseHistoryOcrSyncPayload(_context({'id': '12', 'ocrText': 'x'})), isNull);
    expect(parseHistoryOcrSyncPayload(_context({'id': 12, 'ocrText': 3})), isNull);
  });

  test('非 update 操作的文字识别载荷被忽略', () {
    expect(
      parseHistoryOcrSyncPayload(_context({'id': 12, 'ocrText': 'x'}, method: OpMethod.delete)),
      isNull,
    );
  });

  test('来源与置顶载荷只取自身字段，缺失 ocrText 不影响解析', () {
    final sourceEvent = parseHistorySourceSyncPayload(
      _context({'id': 12, 'source': 'app'}, method: OpMethod.update),
    );
    expect((sourceEvent as HistorySourceSyncEvent).sourceAppId, 'app');
    final topEvent = parseHistoryTopSyncPayload(_context({'id': 12, 'top': true}));
    expect((topEvent as HistoryTopSyncEvent).top, isTrue);
  });

  test('确认事件按模块映射到文字识别 ack', () {
    final ack = ackEventOfModule(
      Module.historyOcr,
      sender: BaseDeviceInfo(guid: 'sender', name: 'sender', type: PlatformType.windows),
      opId: 7,
    );
    expect(ack, isA<HistoryOcrAckSyncEvent>());
    expect(ack?.opId, 7);
  });
}
