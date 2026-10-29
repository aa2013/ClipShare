import 'dart:convert';

import 'package:clipshare/shared/enums/history_content_type.dart';

class SearchFilter {
  String content;
  String startDate;
  String endDate;
  Set<String> tags = {};
  Set<String> devIds = {};
  Set<String> appIds = {};

  /// 仅看未同步记录。
  bool onlyNoSync;

  /// 仅看已同步记录；与 [onlyNoSync] 互斥使用。
  bool onlySynced;
  HistoryContentType type;

  SearchFilter({
    this.content = '',
    this.startDate = '',
    this.endDate = '',
    Set<String>? tags,
    Set<String>? devIds,
    Set<String>? appIds,
    this.onlyNoSync = false,
    this.onlySynced = false,
    this.type = HistoryContentType.all,
  }) {
    this.tags = tags ?? {};
    this.devIds = devIds ?? {};
    this.appIds = appIds ?? {};
  }

  factory SearchFilter.fromJson(Map<String, dynamic> json) {
    return SearchFilter()
      ..content = json['content']
      ..startDate = json['startDate']
      ..endDate = json['endDate']
      ..tags = (json['tags'] as List<dynamic>? ?? []).map((e) => e.toString()).toSet()
      ..devIds = (json['devIds'] as List<dynamic>? ?? []).map((e) => e.toString()).toSet()
      ..appIds = (json['appIds'] as List<dynamic>? ?? []).map((e) => e.toString()).toSet()
      ..onlyNoSync = json['onlyNoSync']
      ..onlySynced = json['onlySynced'] ?? false
      ..type = HistoryContentType.parse(json['type']);
  }

  /// 是否存在搜索框与内容类型以外的详细筛选条件（日期、设备、标签、来源、同步状态）。
  bool get hasDetailCondition {
    return tags.isNotEmpty ||
        devIds.isNotEmpty ||
        appIds.isNotEmpty ||
        onlyNoSync ||
        onlySynced ||
        startDate.isNotEmpty ||
        endDate.isNotEmpty;
  }

  /// 返回新的筛选条件副本；集合字段深拷贝，调用方可安全级联修改。
  SearchFilter copyWith({
    String? content,
    String? startDate,
    String? endDate,
    Set<String>? tags,
    Set<String>? devIds,
    Set<String>? appIds,
    bool? onlyNoSync,
    bool? onlySynced,
    HistoryContentType? type,
  }) {
    return SearchFilter(
      content: content ?? this.content,
      startDate: startDate ?? this.startDate,
      endDate: endDate ?? this.endDate,
      tags: tags ?? Set.of(this.tags),
      devIds: devIds ?? Set.of(this.devIds),
      appIds: appIds ?? Set.of(this.appIds),
      onlyNoSync: onlyNoSync ?? this.onlyNoSync,
      onlySynced: onlySynced ?? this.onlySynced,
      type: type ?? this.type,
    );
  }

  @override
  String toString() {
    return jsonEncode(toJson());
  }

  Map<String, dynamic> toJson() {
    return {
      'content': content,
      'startDate': startDate,
      'endDate': endDate,
      'tags': tags.toList(),
      'devIds': devIds.toList(),
      'appIds': appIds.toList(),
      'onlyNoSync': onlyNoSync,
      'onlySynced': onlySynced,
      'type': type.value,
    };
  }
}
