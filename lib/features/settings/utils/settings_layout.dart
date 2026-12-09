import 'package:flutter/widgets.dart';

/// 宽屏设置页布局常量，左栏导航与右侧内容区共用。
abstract final class SettingsLayout {
  /// 左栏导航宽度：原型分类栏 170，为英文分区标题（如 Backup and Restore）留出余量取 200。
  static const double navWidth = 200;

  /// 右侧内容区统一内边距。
  static const EdgeInsets contentPadding = EdgeInsets.fromLTRB(18, 14, 18, 18);

  /// 分区内容顶部组标题的内边距：底部留 4，与内容自身顶部间距叠加成 12。
  static const EdgeInsets groupLabelPadding = EdgeInsets.fromLTRB(18, 14, 18, 4);
}
