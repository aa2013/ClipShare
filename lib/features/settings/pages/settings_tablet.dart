import 'package:clipshare/core/constants/platform_constants.dart';
import 'package:clipshare/features/settings/enums/settings_section.dart';
import 'package:clipshare/features/settings/pages/level2/settings_general_page.dart';
import 'package:clipshare/features/settings/pages/settings_section_content.dart';
import 'package:clipshare/features/settings/utils/android_environment_resume_refresh.dart';
import 'package:clipshare/features/settings/utils/permission_issue_count.dart';
import 'package:clipshare/features/settings/utils/settings_layout.dart';
import 'package:clipshare/features/settings/utils/settings_search_items.dart';
import 'package:clipshare/features/settings/widgets/nav/settings_nav_rail.dart';
import 'package:clipshare/features/settings/widgets/search/settings_search_results_view.dart';
import 'package:clipshare/l10n/l10n_provider.dart';
import 'package:clipshare/shared/extensions/context_extension.dart';
import 'package:clipshare/shared/widgets/base/sub_page_scope.dart';
import 'package:clipshare_ui/clipshare_ui.dart';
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

class _SettingsTabletPageState extends ConsumerState<SettingsTabletPage> with WidgetsBindingObserver, AndroidEnvironmentResumeRefresh<SettingsTabletPage> {
  final TextEditingController _searchController = TextEditingController();

  /// 当前导航项，默认落在「通用」概览。
  SettingsSection _selectedSection = .appearancePreference;

  String _query = '';

  /// 搜索命中的设置项 id，用于进入分区后闪烁定位。
  String? _highlightedSearchId;

  /// 右侧内容区的二级页栈（许可、更新日志、日志详情等）；非空时覆盖分区内容。
  final List<Widget> _subPages = [];

  /// 暴露给子页面的二级页控制接口；实例保持稳定，避免作用域重建。
  late final SubPageController _subPageController = SubPageController(
    open: _openSubPage,
    pop: _popSubPage,
  );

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
    // iOS 大屏仅存在权限问题时展示通用页；其他平台无需统计权限问题数。
    final generalPermissionIssueCount = isIOS ? countGeneralPermissionIssues(ref) : 0;
    final sections = buildSettingsNavSections(generalPermissionIssueCount: generalPermissionIssueCount);
    // 权限等分区可从通用页或搜索结果进入：不在导航项里，但本平台可用时仍需渲染内容页。
    final selectedVisible = _selectedSection != SettingsSection.general || sections.contains(SettingsSection.general);
    if (!isSettingsSectionAvailable(_selectedSection, context.isCompactScreen) || !selectedVisible) {
      _selectedSection = .appearancePreference;
    }
    // 二级页打开时返回键 / Esc 先退回上一级，栈空时才关闭设置弹窗。
    return PopScope(
      canPop: _subPages.isEmpty,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop || _subPages.isEmpty) {
          return;
        }
        _popSubPage();
      },
      child: Row(
        children: [
          SizedBox(
            width: SettingsLayout.navWidth,
            child: SettingsNavRail(
              sections: sections,
              selected: _selectedSection,
              onSelect: _selectSection,
              searchController: _searchController,
              // 仅桌面端自动聚焦搜索框；移动端平板会自动弹出软键盘，遮挡导航与内容。
              searchAutofocus: isDesktop,
            ),
          ),
          Expanded(
            child: SubPageScope(
              controller: _subPageController,
              child: _buildAnimatedContent(context),
            ),
          ),
        ],
      ),
    );
  }

  /// 右侧内容切换过渡：二级页与分区/搜索之间淡入并轻微横向位移，避免硬切。
  Widget _buildAnimatedContent(BuildContext context) {
    return AnimatedSwitcher(
      duration: context.cMotion.page,
      switchInCurve: Curves.easeOutCubic,
      switchOutCurve: Curves.easeInCubic,
      // 默认布局只按内容尺寸居中，改为铺满内容区避免切换时页面收缩。
      layoutBuilder: (currentChild, previousChildren) {
        return Stack(
          alignment: Alignment.topLeft,
          fit: StackFit.expand,
          children: [
            ...previousChildren,
            if (currentChild != null) currentChild,
          ],
        );
      },
      transitionBuilder: (child, animation) {
        return FadeTransition(
          opacity: animation,
          child: SlideTransition(
            position: Tween<Offset>(
              begin: const Offset(0.04, 0),
              end: Offset.zero,
            ).animate(animation),
            child: child,
          ),
        );
      },
      child: _buildKeyedContent(),
    );
  }

  /// 为右侧内容附加区分身份与层级的 key，AnimatedSwitcher 据此识别内容切换。
  Widget _buildKeyedContent() {
    if (_subPages.isNotEmpty) {
      return KeyedSubtree(
        key: ObjectKey(_subPages.last),
        child: _subPages.last,
      );
    }
    if (_searching) {
      return KeyedSubtree(
        key: const ValueKey('search'),
        child: _buildContent(),
      );
    }
    final contentKey = _selectedSection == .general
        ? const ValueKey('general')
        : ValueKey(_selectedSection);
    return KeyedSubtree(
      key: contentKey,
      child: _buildContent(),
    );
  }

  /// 右侧内容：有二级页时展示栈顶二级页，其次搜索时展示结果列表，否则展示当前分区。
  Widget _buildContent() {
    if (_subPages.isNotEmpty) {
      return _subPages.last;
    }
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

  /// 切换导航项：清空搜索、二级页栈与定位高亮，保证三种形态互斥。
  void _selectSection(SettingsSection section) {
    _searchController.clear();
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() {
      _selectedSection = section;
      _highlightedSearchId = null;
      _subPages.clear();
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
      _subPages.clear();
    });
  }

  /// 打开二级页并压入右侧内容栈顶。
  void _openSubPage(Widget page) {
    setState(() {
      _subPages.add(page);
    });
  }

  /// 返回上一级，弹出栈顶二级页；栈空时不处理。
  void _popSubPage() {
    if (_subPages.isEmpty) {
      return;
    }
    setState(() {
      _subPages.removeLast();
    });
  }
}
