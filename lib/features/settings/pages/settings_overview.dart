import 'package:clipshare/features/settings/enums/settings_section.dart';
import 'package:clipshare/features/settings/utils/android_environment_resume_refresh.dart';
import 'package:clipshare/features/settings/utils/settings_search_items.dart';
import 'package:clipshare/features/settings/widgets/general/settings_general_content.dart';
import 'package:clipshare/features/settings/widgets/search/settings_empty_search_tile.dart';
import 'package:clipshare/features/settings/widgets/search/settings_search_field.dart';
import 'package:clipshare/features/settings/widgets/search/settings_search_result_tile.dart';
import 'package:clipshare/features/settings/widgets/section/settings_section_tile.dart';
import 'package:clipshare/l10n/l10n_provider.dart';
import 'package:clipshare/shared/extensions/context_extension.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// 小屏设置概览页：通用快捷区 + 分区列表，搜索时切换为结果列表。
class SettingsOverviewPage extends ConsumerStatefulWidget {
  final ValueChanged<SettingsSection> onSectionTap;
  final ValueChanged<SettingsSearchItem>? onSearchItemTap;

  const SettingsOverviewPage({
    super.key,
    required this.onSectionTap,
    this.onSearchItemTap,
  });

  @override
  ConsumerState<SettingsOverviewPage> createState() => _SettingsOverviewPageState();
}

class _SettingsOverviewPageState extends ConsumerState<SettingsOverviewPage>
    with WidgetsBindingObserver, AndroidEnvironmentResumeRefresh<SettingsOverviewPage> {
  final TextEditingController _searchController = TextEditingController();
  String _query = '';
  static const padding = EdgeInsets.fromLTRB(16, 4, 16, 8);

  /// 小屏悬浮导航占用的底部留白，滚动内容据此避免末项被遮住。
  double get _compactBottomInset => context.isCompactScreen ? context.compactNavContentInset : 0;

  @override
  void initState() {
    super.initState();
    _searchController.addListener(() {
      setState(() {
        _query = _searchController.text;
      });
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    ref.watch(appLocalizationsProvider);
    final searching = _query.trim().isNotEmpty;
    return PopScope(
      canPop: !searching,
      onPopInvokedWithResult: (bool didPop, dynamic result) {
        if (didPop || !searching) {
          return;
        }
        _clearSearch();
      },
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: padding,
                child: SettingsSearchField(controller: _searchController),
              ),
              Expanded(
                child: CustomScrollView(
                  slivers: [
                    if (!searching)
                      SliverPadding(
                        padding: padding,
                        sliver: SliverToBoxAdapter(
                          child: SettingsGeneralContent(onSectionTap: widget.onSectionTap),
                        ),
                      ),
                    if (searching) buildSearchingResults(searching) else buildSections(),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  List<SettingsSection> getVisibleSections(BuildContext context) {
    return SettingsSection.values
        .where(
          (section) => isSettingsSectionListVisible(section, context.isCompactScreen),
        )
        .toList();
  }

  ///按当前权限和配置状态实时生成搜索结果，避免隐藏设置项仍出现在搜索中
  List<SettingsSearchItem> _buildSearchResults(BuildContext context) {
    return buildAllSettingsSearchItems(context, ref)
        .where(
          (item) => item.matches(_query) && isSettingsSectionAvailable(item.section, context.isCompactScreen),
        )
        .toList();
  }

  ///构建搜索结构
  Widget buildSearchingResults(bool searching) {
    final searchResults = searching ? _buildSearchResults(context) : const <SettingsSearchItem>[];
    return SliverPadding(
      padding: EdgeInsets.fromLTRB(16, 4, 16, 10 + _compactBottomInset),
      sliver: Visibility(
        visible: searchResults.isEmpty,
        replacement: SliverList.separated(
          itemCount: searchResults.length,
          separatorBuilder: (_, __) => const SizedBox(height: 8),
          itemBuilder: (context, index) {
            final item = searchResults[index];
            return SettingsSearchResultTile(
              item: item,
              onTap: () => _onSearchItemTap(context, item),
            );
          },
        ),
        child: const SliverToBoxAdapter(
          child: SettingsEmptySearchTile(),
        ),
      ),
    );
  }

  ///构建一级设置项
  Widget buildSections() {
    final sections = getVisibleSections(context);
    return SliverPadding(
      padding: EdgeInsets.fromLTRB(16, 8, 16, 18 + _compactBottomInset),
      sliver: SliverList.separated(
        itemCount: sections.length,
        separatorBuilder: (_, __) => const SizedBox(height: 8),
        itemBuilder: (context, index) {
          final section = sections[index];
          return SettingsSectionTile(
            section: section,
            onTap: () => widget.onSectionTap(section),
          );
        },
      ),
    );
  }

  ///清除设置搜索状态，用于返回键优先退出搜索而不是关闭设置页
  void _clearSearch() {
    _searchController.clear();
    FocusManager.instance.primaryFocus?.unfocus();
  }

  void _onSearchItemTap(BuildContext context, SettingsSearchItem item) {
    if (!isSearchItemCurrentlyVisible(context, ref, item)) {
      setState(() {});
      return;
    }
    if (widget.onSearchItemTap != null) {
      widget.onSearchItemTap!(item);
      return;
    }
    widget.onSectionTap(item.section);
  }
}
