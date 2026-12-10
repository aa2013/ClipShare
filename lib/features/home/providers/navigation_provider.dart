import 'package:clipshare/l10n/l10n.dart';
import 'package:clipshare/l10n/l10n_provider.dart';
import 'package:material_ui/material_ui.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'navigation_provider.g.dart';

class HomeNavigationItemData {
  final Key? key;
  final IconData icon;
  final String label;

  /// 小屏底栏与节栏使用的短文案；为空时回退 [label]。
  final String? compactLabel;

  /// 是否出现在小屏底栏；规则为大屏侧栏专属，不进小屏。
  final bool showInCompact;

  /// 是否出现在宽屏侧栏底部入口；宽屏传输队列改由底栏弹层承载，不占导航位。
  final bool showInWide;

  const HomeNavigationItemData({
    this.key,
    required this.icon,
    required this.label,
    this.compactLabel,
    this.showInCompact = true,
    this.showInWide = true,
  });

  /// 小屏场景实际展示的文案：短文案优先，避免底栏条目被截断。
  String get resolvedCompactLabel => compactLabel ?? label;
}

const _rulesNavItemKey = Key('rules-nav');
const settingsNavItemKey = Key('settings-nav');

/// 生成首页导航项统一数据源。
///
/// 依赖当前翻译对象后，首页、左侧导航和底部导航都会在语言切换完成后重新构建。
@Riverpod(keepAlive: true)
List<HomeNavigationItemData> homeNavigationItems(Ref ref) {
  ref.watch(appLocalizationsProvider);
  return _buildHomeNavigationItems();
}

/// 构建首页导航项基础数据。
///
/// 导航文案在这里统一取值，避免页面层分别拼装时遗漏语言依赖。
List<HomeNavigationItemData> _buildHomeNavigationItems() {
  final items = [
    HomeNavigationItemData(
      icon: Icons.history,
      label: l10n.historyRecord,
      compactLabel: l10n.compactNavHistory,
    ),
    HomeNavigationItemData(
      icon: Icons.devices_rounded,
      label: l10n.myDevice,
      compactLabel: l10n.compactNavDevices,
    ),
    HomeNavigationItemData(
      icon: Icons.sync_alt_outlined,
      label: l10n.fileTransfer,
      compactLabel: l10n.compactNavTransfer,
      showInWide: false,
    ),
    HomeNavigationItemData(
      key: _rulesNavItemKey,
      icon: Icons.code_outlined,
      label: l10n.rulesManagement,
      showInCompact: false,
    ),
    HomeNavigationItemData(
      key: settingsNavItemKey,
      icon: Icons.settings,
      label: l10n.appSettings,
      compactLabel: l10n.compactNavSettings,
    ),
  ];
  assert(() {
    items.add(
      const HomeNavigationItemData(
        icon: Icons.bug_report_outlined,
        label: 'Debug',
      ),
    );
    return true;
  }());
  return items;
}
