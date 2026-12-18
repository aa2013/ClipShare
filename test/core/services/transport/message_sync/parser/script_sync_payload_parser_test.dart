import 'package:clipshare/core/database/tables/script.dart';
import 'package:clipshare/core/services/device/local_device_info.dart';
import 'package:clipshare/core/services/transport/message_sync/message_sync_event.dart';
import 'package:clipshare/core/services/transport/message_sync/parser/script_sync_payload_parser.dart';
import 'package:clipshare/core/services/transport/message_sync/parser/sync_payload_context.dart';
import 'package:clipshare/shared/enums/sync_source.dart';
import 'package:clipshare/shared/extensions/platform_extension.dart';
import 'package:clipshare/shared/models/history/module.dart';
import 'package:clipshare/shared/models/history/op_method.dart';
import 'package:flutter_test/flutter_test.dart';

final _sender = BaseDeviceInfo(
  guid: 'sender-guid',
  name: 'sender',
  type: PlatformType.windows,
);

const _time = '2026-01-01 00:00:00';
const _opId = 99;

/// 构造脚本同步载荷底稿。
Script _script() {
  return const Script(
    id: 1,
    name: 'trim',
    description: 'remove spaces',
    supportedTypes: 'Text,Sms',
    scriptContent: 'return { content = params.content }',
    enabled: true,
    order: 1,
    version: 100,
  );
}

/// 构造解析上下文，操作元信息固定以便断言透传。
SyncPayloadContext _context(
  Map<String, dynamic> data, {
  OpMethod method = OpMethod.add,
  SyncSource source = SyncSource.direct,
}) {
  return SyncPayloadContext(
    sender: _sender,
    method: method,
    opId: _opId,
    time: _time,
    source: source,
    data: data,
  );
}

/// 断言事件完整透传上下文中的操作元信息。
void _expectContextMeta(
  MessageSyncEvent event, {
  OpMethod method = OpMethod.add,
  SyncSource source = SyncSource.direct,
}) {
  expect(event.sender, same(_sender));
  expect(event.method, method);
  expect(event.opId, _opId);
  expect(event.time, _time);
  expect(event.source, source);
}

void main() {
  group('parseScriptSyncPayload', () {
    test('returns null for empty data', () {
      expect(parseScriptSyncPayload(_context(<String, dynamic>{})), isNull);
    });

    test('returns null for invalid id or version types', () {
      expect(
        parseScriptSyncPayload(
          _context(<String, dynamic>{'id': '1', 'version': 1}),
        ),
        isNull,
      );
      expect(
        parseScriptSyncPayload(
          _context(<String, dynamic>{'id': 1, 'version': '1'}),
        ),
        isNull,
      );
    });

    test('parses script payload and forwards context meta', () {
      final script = _script();

      final event = parseScriptSyncPayload(
        _context(scriptToSyncPayload(script)),
      );

      expect(event, isA<ScriptSyncEvent>());
      final scriptEvent = event! as ScriptSyncEvent;
      _expectContextMeta(scriptEvent);
      expect(scriptEvent.module, Module.script);
      expect(scriptEvent.script.id, script.id);
      expect(scriptEvent.script.name, script.name);
      expect(scriptEvent.script.description, script.description);
      expect(scriptEvent.script.supportedTypes, script.supportedTypes);
      expect(scriptEvent.script.scriptContent, script.scriptContent);
      expect(scriptEvent.script.enabled, isTrue);
      expect(scriptEvent.script.version, script.version);
    });

    test('returns null when required fields are missing', () {
      final payload = scriptToSyncPayload(_script())..remove('name');

      expect(parseScriptSyncPayload(_context(payload)), isNull);
    });

    test('forwards sync source and method to event', () {
      final event = parseScriptSyncPayload(
        _context(
          scriptToSyncPayload(_script()),
          method: OpMethod.delete,
          source: SyncSource.storage,
        ),
      );

      expect(event, isA<ScriptSyncEvent>());
      _expectContextMeta(
        event! as ScriptSyncEvent,
        method: OpMethod.delete,
        source: SyncSource.storage,
      );
    });
  });
}
