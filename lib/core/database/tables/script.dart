import 'package:clipshare/shared/enums/history_content_type.dart';
import 'package:clipshare/shared/models/script/script_item.dart';

import '../app_database.dart';

export '../app_database.dart' show Script;

/// 将脚本适用类型编码为逗号分隔的 HistoryContentType.value 列表。
String encodeScriptTypes(Iterable<HistoryContentType> types) {
  final selected = types
      .where((type) => type != .unknown && type != .all)
      .toSet();
  return HistoryContentType.values
      .where(selected.contains)
      .map((type) => type.value)
      .join(',');
}

/// 解码脚本适用类型，忽略空项与未知类型。
Set<HistoryContentType> parseScriptTypes(String raw) {
  final result = <HistoryContentType>{};
  for (final part in raw.split(',')) {
    final value = part.trim();
    if (value.isEmpty) {
      continue;
    }
    final type = HistoryContentType.parse(value);
    if (type == .unknown || type == .all) {
      continue;
    }
    result.add(type);
  }
  return result;
}

/// 将脚本领域对象转换为数据库行对象。
Script scriptFromItem(ScriptItem item) {
  return Script(
    id: item.id,
    name: item.name,
    description: item.description,
    supportedTypes: encodeScriptTypes(item.supportedTypes),
    scriptContent: item.scriptContent,
    enabled: item.enabled,
    order: item.order,
    version: item.version,
  );
}

/// 脚本同步载荷。
Map<String, dynamic> scriptToSyncPayload(Script script) {
  return script.toJson();
}

/// 从同步载荷还原脚本，兼容缺失的可选字段。
Script scriptFromSyncJson(Map<String, dynamic> payload) {
  return Script(
    id: payload['id'] as int,
    name: payload['name'] as String,
    description: payload['description'] as String? ?? '',
    supportedTypes: payload['supportedTypes'] as String? ?? '',
    scriptContent: payload['scriptContent'] as String,
    enabled: payload['enabled'] as bool? ?? false,
    order: payload['order'] as int? ?? 0,
    version: payload['version'] as int,
  );
}

/// 构造空脚本占位，供缺失数据同步删除流程使用。
Script emptyScript({int id = 0}) {
  return Script(
    id: id,
    name: '',
    description: '',
    supportedTypes: '',
    scriptContent: '',
    enabled: false,
    order: 0,
    version: 0,
  );
}

/// 脚本行对象的业务扩展。
extension ScriptExt on Script {
  /// 深拷贝脚本。
  Script copy() => Script.fromJson(toJson());

  /// 转换为领域对象。
  ScriptItem toModel() {
    return ScriptItem(
      id: id,
      name: name,
      description: description,
      supportedTypes: parseScriptTypes(supportedTypes),
      scriptContent: scriptContent,
      enabled: enabled,
      order: order,
      version: version,
    );
  }
}
