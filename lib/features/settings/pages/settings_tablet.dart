import 'package:clipshare/features/settings/enums/settings_section.dart';
import 'package:clipshare/features/settings/pages/level2/settings_general_page.dart';
import 'package:clipshare/features/settings/pages/settings_section_content.dart';
import 'package:clipshare/features/settings/utils/android_environment_resume_refresh.dart';
import 'package:clipshare/features/settings/utils/settings_layout.dart';
import 'package:clipshare/features/settings/utils/settings_nav_sections.dart';
import 'package:clipshare/features/settings/utils/settings_search_items.dart';
import 'package:clipshare/features/settings/widgets/nav/settings_nav_rail.dart';
import 'package:clipshare/features/settings/widgets/search/settings_search_results_view.dart';
import 'package:clipshare/l10n/l10n_provider.dart';
import 'package:clipshare/shared/extensions/context_extension.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// 宽屏设置页：左侧分类导航 + 右侧分区内容。
///
/// 后续嵌入设置弹窗时可直接复用本壳层。
class SettingsTabletPage extends ConsumerStatefulWidget {
  const SettingsTabletPage({super.key});

  @override
  ConsumerState<SettingsTabletPage> createState() => _SettingsTabletPageState();
}

class _SettingsTabletPageState extends ConsumerState<SettingsTabletPage>
    with WidgetsBindingObserver, AndroidEnvironmentResumeRefresh<SettingsTabletPage> {
  final TextEditingController _searchController = TextEditingController();

  /// 当前导航项，默认落在「通用」概览。
  SettingsSection _selectedSection = .general;

  String _query = '';

  /// 搜索命中的设置项 id，用于进入分区后闪烁定位。
  String? _highlightedSearchId;

  bool get _searching => _query.trim().isNotEmpty;

  @override
  void initState() {
    super.initState();
    _searchController.addListener(_onSearchChanged);
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  /// 输入即切换右侧内容：有关键词时展示结果列表，同时丢弃上一次定位高亮。
  void _onSearchChanged() {
    final query = _searchController.text;
    if (query == _query) {
      return;
    }
    setState(() {
      _query = query;
      if (query.trim().isNotEmpty) {
        _highlightedSearchId = null;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    ref.watch(appLocalizationsProvider);
    final sections = buildSettingsNavSections();
    // 权限等分区可从通用页或搜索结果进入：不在导航项里，但本平台可用时仍需渲染内容页。
    if (!isSettingsSectionAvailable(_selectedSection, context.isCompactScreen)) {
      _selectedSection = .general;
    }
    return Row(
      children: [
        SizedBox(
          width: SettingsLayout.navWidth,
          child: SettingsNavRail(
            sections: sections,
            selected: _selectedSection,
            onSelect: _selectSection,
            searchController: _searchController,
          ),
        ),
        Expanded(child: _buildContent()),
      ],
    );
  }

  /// 右侧内容：搜索时展示结果列表，否则展示通用页或当前分区的二级内容。
  Widget _buildContent() {
    if (_searching) {
      return SettingsSearchResultsView(
        query: _query,
        onItemTap: _jumpToSearchItem,
      );
    }
    if (_selectedSection == .general) {
      return SettingsGeneralPage(
        onSectionTap: _selectSection,
        highlightedSearchId: _highlightedSearchId,
      );
    }
    return SettingsSectionContentPage(
      section: _selectedSection,
      embedded: true,
      highlightedSearchId: _highlightedSearchId,
    );
  }

  /// 切换导航项：清空搜索与定位高亮，保证搜索/分类两种形态互斥。
  void _selectSection(SettingsSection section) {
    _searchController.clear();
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() {
      _selectedSection = section;
      _highlightedSearchId = null;
    });
  }

  /// 点击搜索结果：清搜索后携带搜索项 id 进入分区，由设置行自身闪烁定位。
  void _jumpToSearchItem(SettingsSearchItem item) {
    // 结果项可能因权限状态变化失效，点击时复核，避免落到空白分区。
    if (!isSearchItemCurrentlyVisible(context, ref, item)) {
      setState(() {});
      return;
    }
    final searchId = item.searchId;
    _searchController.clear();
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() {
      _selectedSection = item.section;
      _highlightedSearchId = searchId.isEmpty ? null : searchId;
    });
  }
}
