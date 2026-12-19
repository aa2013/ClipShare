import 'dart:convert';

import 'package:clipshare/l10n/l10n.dart';
import 'package:clipshare/shared/enums/history_content_type.dart';

/// 自定义脚本条目：对单条历史执行一次输入到输出的处理。
///
/// [persist] 不在模型中保存，由脚本每次执行结果决定是否写回历史记录。
class ScriptItem implements Comparable<ScriptItem> {
  final int id;
  String name;
  String description;
  Set<HistoryContentType> supportedTypes;
  String scriptContent;
  bool enabled;
  int order;
  int version;
  bool isNewData;

  ScriptItem({
    required this.id,
    required this.name,
    required this.description,
    required this.supportedTypes,
    required this.scriptContent,
    required this.enabled,
    required this.order,
    required this.version,
    this.isNewData = false,
  });

  /// 是否可处理指定历史类型。
  ///
  /// 除声明匹配外，还必须属于当前版本开放的类型范围。
  bool supportsType(HistoryContentType type) {
    return enabled && type.scriptSupported && supportedTypes.contains(type);
  }

  /// 校验脚本配置，返回错误文案；合法时返回 null。
  String? validate() {
    if (name.trim().isEmpty) {
      return l10n.scriptNameRequired;
    }
    if (!supportedTypes.any((type) => type.scriptSupported)) {
      return l10n.scriptSupportedTypesRequired;
    }
    if (scriptContent.trim().isEmpty) {
      return l10n.scriptContentRequired;
    }
    return null;
  }

  /// 深拷贝当前条目，供编辑表单与选中项隔离。
  ScriptItem copy() {
    return ScriptItem(
      id: id,
      name: name,
      description: description,
      supportedTypes: {...supportedTypes},
      scriptContent: scriptContent,
      enabled: enabled,
      order: order,
      version: version,
      isNewData: isNewData,
    );
  }

  Map<String, dynamic> toJson() {
    final sortedTypes = HistoryContentType.values
        .where((type) => supportedTypes.contains(type))
        .map((type) => type.value)
        .toList();
    return {
      'id': id,
      'name': name,
      'description': description,
      'supportedTypes': sortedTypes,
      'scriptContent': scriptContent,
      'enabled': enabled,
      'order': order,
      'version': version,
      'isNewData': isNewData,
    };
  }

  /// 按排序序号升序比较，序号相同时按 id 升序，保证列表顺序稳定。
  @override
  int compareTo(ScriptItem other) {
    final orderCompare = order.compareTo(other.order);
    if (orderCompare != 0) {
      return orderCompare;
    }
    return id.compareTo(other.id);
  }

  @override
  String toString() {
    return jsonEncode(toJson());
  }
}
