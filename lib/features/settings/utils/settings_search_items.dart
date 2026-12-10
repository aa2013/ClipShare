import 'package:clipshare/features/settings/enums/settings_section.dart';
import 'package:clipshare/features/settings/utils/settings_section_view_factory.dart';
import 'package:clipshare/features/settings/widgets/general/general_setting_entries.dart';
import 'package:clipshare/shared/extensions/context_extension.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// 汇总所有分区当前可见的可搜索项。
///
/// 结果项来自各分区自身构建的设置行，因此隐藏项不会出现在搜索里；
/// 「通用」页没有独立分区视图，可搜索项由概览行定义直接提供。
List<SettingsSearchItem> buildAllSettingsSearchItems(BuildContext context, WidgetRef ref) {
  final items = <SettingsSearchItem>[
    ...buildGeneralSettingSearchItems(context, ref),
  ];
  for (final section in SettingsSection.values) {
    final view = buildSettingsSectionView(section, embedded: true);
    final sectionItems = view?.buildSearchItems(context, ref) ?? const <SettingsSearchItem>[];
    items.addAll(sectionItems);
  }
  return items;
}

/// 确认搜索项当前仍可见，防止权限状态刚变化时点击跳到空白设置页。
bool isSearchItemCurrentlyVisible(
  BuildContext context,
  WidgetRef ref,
  SettingsSearchItem item,
) {
  return buildAllSettingsSearchItems(context, ref).any((currentItem) {
    return currentItem.section == item.section &&
        currentItem.searchId == item.searchId &&
        isSettingsSectionAvailable(currentItem.section, context.isCompactScreen);
  });
}
