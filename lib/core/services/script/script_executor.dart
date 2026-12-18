import 'dart:convert';

import 'package:clipshare/core/database/app_database.dart';
import 'package:clipshare/l10n/l10n.dart';
import 'package:clipshare/shared/enums/history_content_type.dart';
import 'package:clipshare/shared/models/script/script_exec_result.dart';

/// 脚本执行超时。
const Duration scriptExecTimeout = Duration(seconds: 60);

/// 脚本在 Lua 沙箱中的函数 hash，避免与规则 id 冲突。
String scriptLuaHash(int id) => 'script_$id';

/// 构造脚本输入参数（历史记录只读快照）。
Map<String, dynamic> buildScriptParams(History history) {
  return {
    'id': history.id,
    'type': HistoryContentType.parse(history.type).name,
    'content': history.content,
    'extracted': history.extracted,
    'source': history.source,
  };
}

/// 将 Lua 沙箱返回的原始字符串解析为脚本输出并校验字段。
ScriptExecResult parseScriptOutput(
  String raw, {
  required HistoryContentType type,
}) {
  final text = raw.trim();
  if (text.isEmpty) {
    return ScriptExecResult.error(l10n.scriptInvalidResult);
  }
  dynamic decoded;
  try {
    decoded = jsonDecode(raw);
  } catch (_) {
    return ScriptExecResult.error(text);
  }
  if (decoded is! Map) {
    return ScriptExecResult.error(l10n.scriptInvalidResult);
  }
  final map = decoded.map((key, value) => MapEntry(key.toString(), value));

  // 历史类型属于固定元数据，脚本只能原样返回或省略。
  if (map.containsKey('type')) {
    final returnedType = map['type'];
    if (returnedType != type.name && returnedType != type.value) {
      return ScriptExecResult.error(l10n.scriptTypeImmutable);
    }
  }

  final content = map['content'];
  if (content is! String) {
    return ScriptExecResult.error(l10n.scriptContentInvalid);
  }

  final persistValue = map['persist'];
  if (persistValue != null && persistValue is! bool) {
    return ScriptExecResult.error(l10n.scriptPersistInvalid);
  }

  var hasExtracted = false;
  String? extracted;
  if (map.containsKey('extracted')) {
    final extractedValue = map['extracted'];
    if (extractedValue != null && extractedValue is! String) {
      return ScriptExecResult.error(l10n.scriptInvalidResult);
    }
    hasExtracted = true;
    extracted = extractedValue is String && extractedValue.isNotEmpty
        ? extractedValue
        : null;
  }

  if (type == .notification) {
    try {
      final parsed = jsonDecode(content);
      if (parsed is! Map) {
        return ScriptExecResult.error(l10n.scriptNotificationContentInvalid);
      }
    } catch (_) {
      return ScriptExecResult.error(l10n.scriptNotificationContentInvalid);
    }
  }

  return ScriptExecResult.success(
    ScriptOutput(
      content: content,
      hasExtracted: hasExtracted,
      extracted: extracted,
      persist: persistValue == true,
    ),
  );
}
