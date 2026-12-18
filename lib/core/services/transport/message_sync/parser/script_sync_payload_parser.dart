import 'package:clipshare/core/database/tables/script.dart';
import 'package:clipshare/core/services/transport/message_sync/message_sync_event.dart';

import 'sync_payload_context.dart';

/// 解析自定义脚本同步载荷。
MessageSyncEvent? parseScriptSyncPayload(SyncPayloadContext context) {
  final payload = context.data;
  if (payload['id'] is! int || payload['version'] is! int) {
    return null;
  }
  try {
    return ScriptSyncEvent(
      sender: context.sender,
      method: context.method,
      opId: context.opId,
      time: context.time,
      source: context.source,
      script: scriptFromSyncJson(payload),
    );
  } catch (_) {
    return null;
  }
}
