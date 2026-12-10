import 'package:clipshare/features/data_cleanup/pages/data_cleanup_page.dart';
import 'package:clipshare/features/settings/enums/settings_search_key.dart';
import 'package:clipshare/features/settings/enums/settings_section.dart';
import 'package:clipshare/features/settings/pages/settings_section_view_base.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// 设置分区中的数据清理适配视图，复用数据清理页面。
class SettingsDataCleanupPage extends SettingsSectionView {
  const SettingsDataCleanupPage({
    super.key,
    super.embedded,
  }) : super(section: .dataCleanup);

  @override
  List<Widget> buildCards(BuildContext context, WidgetRef ref) {
    return [const DataCleanupPage()];
  }

  @override
  List<SettingsSearchItem> buildSearchItems(BuildContext context, WidgetRef ref) {
    return [
      SettingsSearchItem(
        section: section,
        searchKeys: const [.dataCleanup],
        searchId: SettingsSearchKey.dataCleanup.name,
      ),
    ];
  }

  /// 宿主只提供标题栏并给出有界高度，分类切换常驻、内容区由页面自行滚动；
  /// 不能走基类的卡片列表，列表高度无界，容纳不了页面内的 Expanded。
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return const DataCleanupPage();
  }
}
