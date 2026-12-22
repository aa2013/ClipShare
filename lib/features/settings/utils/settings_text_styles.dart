import 'package:clipshare/shared/extensions/context_extension.dart';
import 'package:clipshare_ui/clipshare_ui.dart';
import 'package:material_ui/material_ui.dart';

/// 设置页辅助说明文字的统一样式入口。
///
/// 设置页的一级副标题、二级页副标题和设置项说明都使用同一套
/// 颜色层级，避免在各个 widget 中散落重复的透明度与行高配置。
abstract final class SettingsTextStyles {
  static const double _subtitleAlpha = 0.68;
  static const double _subtitleIconAlpha = 0.56;
  static const double _overviewSubtitleHeight = 1.18;
  static const double _settingDescriptionHeight = 1.25;

  /// 标题与描述文本之间的垂直间距。
  static const double titleDescriptionGap = 2;

  /// 一级分区卡四边内边距。
  static const double sectionTilePadding = 14;

  /// 单行标题 + 单行设置项描述的内容高度，无描述设置行以此作为最小高度。
  static const double settingRowContentHeight =
      CTextTheme.fs200 * CTextTheme.lhNormal + titleDescriptionGap + CTextTheme.fs200 * _settingDescriptionHeight;

  /// 单行标题 + 单行分区副标题的内容高度，无副标题一级分区卡以此作为最小高度。
  static const double sectionTileContentHeight =
      CTextTheme.fs200 * CTextTheme.lhNormal + titleDescriptionGap + CTextTheme.fs100 * CTextTheme.lhNormal;

  static Color subtitleColor(BuildContext context) {
    return context.colorScheme.onSurface.withValues(
          alpha: _subtitleAlpha,
        );
  }

  static Color subtitleIconColor(BuildContext context) {
    return context.colorScheme.onSurface.withValues(
          alpha: _subtitleIconAlpha,
        );
  }

  static TextStyle? overviewSubtitle(BuildContext context) {
    return context.textTheme.bodySmall?.copyWith(
          color: subtitleColor(context),
          height: _overviewSubtitleHeight,
        );
  }

  static TextStyle? sectionSubtitle(BuildContext context) {
    return context.textTheme.bodySmall?.copyWith(
          color: subtitleColor(context),
        );
  }

  static TextStyle settingDescription(BuildContext context) {
    return context.textTheme.bodyMedium!.copyWith(
          color: subtitleColor(context),
          height: _settingDescriptionHeight,
        );
  }
}
