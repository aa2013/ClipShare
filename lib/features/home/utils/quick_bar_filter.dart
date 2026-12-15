import 'package:clipshare/core/settings/quick_bar/quick_bar_item_config.dart';
import 'package:clipshare/shared/models/history/search_filter.dart';

/// 当前筛选命中的快捷项 key；无对应条目时返回空串，不高亮任何 chip。
String activeQuickBarKey(List<QuickBarItemConfig> items, SearchFilter filter) {
  for (final item in items) {
    if (isQuickBarItemActive(item, filter)) {
      return item.key;
    }
  }
  return '';
}

/// 按快捷项 key 查找条目；未知 key 返回 null。
QuickBarItemConfig? quickBarItemByKey(
  List<QuickBarItemConfig> items,
  String key,
) {
  for (final item in items) {
    if (item.key == key) {
      return item;
    }
  }
  return null;
}

/// 快捷项是否为当前筛选的激活项。
///
/// 快捷栏只支持单选：类型与标签互斥，「全部」要求两者皆无；
/// 标签条目仅在标签筛选恰为该标签时激活，多标签筛选不会同时点亮多个条目。
bool isQuickBarItemActive(QuickBarItemConfig item, SearchFilter filter) {
  final tag = item.tag;
  if (tag != null) {
    final tags = filter.tags;
    return filter.type == .all && tags.length == 1 && tags.contains(tag);
  }
  if (item.isAll) {
    return filter.type == .all && filter.tags.isEmpty;
  }
  return filter.type == item.type && filter.tags.isEmpty;
}

/// 将快捷项条件应用到筛选器。
///
/// 快捷栏只保留当前条目的单一条件，切换条目时清空另一维度，
/// 其他筛选条件（日期、设备、来源等）保持不变。
SearchFilter applyQuickBarItemFilter(
  SearchFilter filter,
  QuickBarItemConfig item,
) {
  final tag = item.tag;
  if (tag != null) {
    return filter.copyWith(type: .all, tags: {tag});
  }
  if (item.isAll) {
    return filter.copyWith(type: .all, tags: {});
  }
  return filter.copyWith(type: item.type, tags: {});
}
