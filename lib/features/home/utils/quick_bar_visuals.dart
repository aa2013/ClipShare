import 'package:clipshare/core/settings/quick_bar/quick_bar_item_config.dart';
import 'package:clipshare/core/settings/quick_bar/quick_bar_tone.dart';
import 'package:clipshare/features/history/utils/history_content_type_color.dart';
import 'package:clipshare/l10n/l10n.dart';
import 'package:clipshare/shared/enums/history_content_type.dart';
import 'package:clipshare_ui/clipshare_ui.dart';
import 'package:material_ui/material_ui.dart';

/// 快捷栏条目展示名：类型用本地化名称，标签带 # 前缀。
String quickBarItemLabel(QuickBarItemConfig item) {
  final tag = item.tag;
  if (tag != null) {
    return '#$tag';
  }
  return item.type?.label ?? '';
}

/// 条目未覆盖颜色时的默认色：类型沿用内容类型语义色，标签用信息蓝。
Color quickBarItemDefaultColor(
  BuildContext context,
  QuickBarItemConfig item,
) {
  final type = item.type;
  if (type != null) {
    return historyContentTypeColor(context, type);
  }
  return context.appColors.info;
}

/// 快捷 chip 行条目：文案与色点颜色跟随快捷项配置。
List<CChipRowItem> quickBarChipItems(
  BuildContext context,
  List<QuickBarItemConfig> items,
) {
  return [
    for (final item in items)
      CChipRowItem(
        key: item.key,
        label: quickBarItemLabel(item),
        color: quickBarItemColor(context, item),
      ),
  ];
}

/// 条目最终色块颜色：自定义色 > 预置色档 > 默认色。
Color quickBarItemColor(BuildContext context, QuickBarItemConfig item) {
  final colorArgb = item.colorArgb;
  if (colorArgb != null) {
    return Color(colorArgb);
  }
  final tone = item.tone;
  if (tone != null) {
    return quickBarToneColor(context, tone);
  }
  return quickBarItemDefaultColor(context, item);
}

/// 预置色档对应的主题色。
Color quickBarToneColor(BuildContext context, QuickBarTone tone) {
  final colors = context.appColors;
  return switch (tone) {
    .brand => colors.brandFill,
    .info => colors.info,
    .success => colors.success,
    .warning => colors.warning,
    .danger => colors.danger,
  };
}

/// 颜色面板选项：默认色 + 五个预置色档；value 空串表示回到默认色。
List<CColorOption> quickBarColorOptions(
  BuildContext context,
  QuickBarItemConfig item,
) {
  return [
    CColorOption(
      value: '',
      color: quickBarItemDefaultColor(context, item),
      label: l10n.sidebarQuickAccessToneDefault,
    ),
    CColorOption(
      value: QuickBarTone.brand.name,
      color: quickBarToneColor(context, .brand),
      label: l10n.sidebarQuickAccessToneBrand,
    ),
    CColorOption(
      value: QuickBarTone.info.name,
      color: quickBarToneColor(context, .info),
      label: l10n.sidebarQuickAccessToneInfo,
    ),
    CColorOption(
      value: QuickBarTone.success.name,
      color: quickBarToneColor(context, .success),
      label: l10n.sidebarQuickAccessToneSuccess,
    ),
    CColorOption(
      value: QuickBarTone.warning.name,
      color: quickBarToneColor(context, .warning),
      label: l10n.sidebarQuickAccessToneWarning,
    ),
    CColorOption(
      value: QuickBarTone.danger.name,
      color: quickBarToneColor(context, .danger),
      label: l10n.sidebarQuickAccessToneDanger,
    ),
  ];
}

/// 内容类型条目的候选键（「全部」固定存在，不参与选择）。
String quickBarTypePickerKey(HistoryContentType type) => 'type:${type.value}';

/// 标签条目的候选键。
String quickBarTagPickerKey(String tag) => 'tag:$tag';
