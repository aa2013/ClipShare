import 'package:clipshare/features/settings/enums/settings_section.dart';
import 'package:clipshare/features/settings/utils/android_environment_resume_refresh.dart';
import 'package:clipshare/features/settings/utils/settings_search_items.dart';
import 'package:clipshare/features/settings/widgets/card/setting_search_highlight_scope.dart';
import 'package:clipshare/features/settings/widgets/general/settings_general_content.dart';
import 'package:clipshare/features/settings/widgets/search/settings_search_empty.dart';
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

  /// 通用页没有独立路由，搜索结果回到概览后据此定位并闪烁对应设置行。
  String? _highlightedSearchId;
  static const padding = EdgeInsets.fromLTRB(16, 4, 16, 8);

  /// 小屏悬浮导航占用的底部留白，滚动内容据此避免末项被遮住。
  double get _compactBottomInset => context.isCompactScreen ? context.compactNavContentInset : 0;

  @override
  void initState() {
    super.initState();
    _searchController.addListener(() {
      final query = _searchController.text;
      setState(() {
        _query = query;
        // 重新输入搜索词时丢弃上一次通用页定位。
        if (query.trim().isNotEmpty) {
          _highlightedSearchId = null;
        }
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
          child: CustomScrollView(
            slivers: [
              //搜索框作为滚动内容首项，与设置页一同滚动
              SliverPadding(
                padding: padding,
                sliver: SliverToBoxAdapter(
                  child: SettingsSearchField(controller: _searchController),
                ),
              ),
              if (!searching)
                SliverPadding(
                  padding: padding,
                  sliver: SliverToBoxAdapter(
                    child: SettingSearchHighlightScope(
                      searchId: _highlightedSearchId,
                      child: SettingsGeneralContent(
                        onSectionTap: widget.onSectionTap,
                        showForwardStatus: true,
                      ),
                    ),
                  ),
                ),
              if (searching) buildSearchingResults(searching) else buildSections(),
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
          child: SettingsSearchEmpty(),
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
    // 通用页没有独立路由，点击结果直接回到概览并定位到对应设置行。
    if (item.section == .general) {
      FocusManager.instance.primaryFocus?.unfocus();
      setState(() {
        _highlightedSearchId = item.searchId.isEmpty ? null : item.searchId;
      });
      _clearSearch();
      return;
    }
    if (widget.onSearchItemTap != null) {
      widget.onSearchItemTap!(item);
      return;
    }
    widget.onSectionTap(item.section);
  }
}
