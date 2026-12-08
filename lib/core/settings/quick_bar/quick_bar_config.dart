import 'dart:convert';

import 'package:clipshare/shared/enums/history_content_type.dart';
import 'package:clipshare/shared/utils/log.dart';

import 'quick_bar_item_config.dart';

const _tag = 'QuickBarConfig';

/// 快捷栏配置：条目顺序与每项颜色覆盖。
class QuickBarConfig {
  const QuickBarConfig({
    required this.version,
    required this.items,
  });

  /// 初始版本号
  static const int initialVersion = 1;

  final int version;
  final List<QuickBarItemConfig> items;

  /// 首次使用的默认配置：「全部」+ 全部可筛选内容类型。
  static QuickBarConfig get defaults {
    return QuickBarConfig(
      version: initialVersion,
      items: [
        const QuickBarItemConfig.all(),
        for (final type in HistoryContentType.filterable)
          if (type != .all) QuickBarItemConfig.forType(type),
      ],
    );
  }

  /// 归一化条目：「全部」固定首位、去重、丢弃非法项。
  List<QuickBarItemConfig> normalizedItems() {
    final seen = <String>{'all'};
    final result = <QuickBarItemConfig>[const QuickBarItemConfig.all()];
    for (final item in items) {
      if (item.isAll) {
        continue;
      }
      if (seen.add(item.key)) {
        result.add(item);
      }
    }
    return result;
  }

  /// 解析数据库中存储的配置，格式非法时返回 null。
  static QuickBarConfig? tryParse(String json) {
    try {
      return QuickBarConfig.fromJson(json);
    } catch (err, stack) {
      logger.error(_tag, err, stack);
      return null;
    }
  }

  factory QuickBarConfig.fromJson(String json) {
    final map = jsonDecode(json);
    final rawItems = map is Map ? map['items'] : null;
    final items = <QuickBarItemConfig>[];
    if (rawItems is List) {
      for (final raw in rawItems) {
        if (raw is! Map) {
          continue;
        }
        final item = QuickBarItemConfig.tryFromJson(Map<String, dynamic>.from(raw));
        if (item != null) {
          items.add(item);
        }
      }
    }
    if (items.isEmpty) {
      // 全部条目都非法时按损坏配置处理，回退默认。
      return defaults;
    }
    return QuickBarConfig(
      version: map is Map ? (map['version'] as num?)?.toInt() ?? initialVersion : initialVersion,
      items: items,
    )._normalized();
  }

  /// 解析后立即归一化，保证配置可直接使用。
  QuickBarConfig _normalized() {
    return QuickBarConfig(version: version, items: normalizedItems());
  }

  Map<String, dynamic> toJson() {
    return {
      'version': version,
      'items': [for (final item in normalizedItems()) item.toJson()],
    };
  }

  @override
  String toString() {
    return jsonEncode(toJson());
  }
}
