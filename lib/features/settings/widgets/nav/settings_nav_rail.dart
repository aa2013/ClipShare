import 'package:clipshare/features/settings/enums/settings_section.dart';
import 'package:clipshare/features/settings/widgets/nav/settings_nav_item.dart';
import 'package:clipshare/features/settings/widgets/search/settings_search_field.dart';
import 'package:clipshare/l10n/l10n_provider.dart';
import 'package:clipshare_ui/clipshare_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// 宽屏设置左栏：搜索 + 分类导航。
class SettingsNavRail extends ConsumerWidget {
  final List<SettingsSection> sections;
  final SettingsSection selected;
  final ValueChanged<SettingsSection> onSelect;
  final TextEditingController searchController;

  /// 是否让搜索框自动聚焦。
  final bool searchAutofocus;

  const SettingsNavRail({
    super.key,
    required this.sections,
    required this.selected,
    required this.onSelect,
    required this.searchController,
    this.searchAutofocus = false,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(appLocalizationsProvider);
    final sp = context.cSpacings;
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(sp.sp2, sp.sp3, sp.sp2, sp.sp2),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SettingsSearchField(controller: searchController, autofocus: searchAutofocus),
            SizedBox(height: sp.sp2),
            Expanded(
              child: ListView.separated(
                primary: false,
                padding: EdgeInsets.zero,
                itemCount: sections.length,
                separatorBuilder: (context, index) => SizedBox(height: sp.sp1),
                itemBuilder: (context, index) {
                  final section = sections[index];
                  return SettingsNavItem(
                    icon: section.icon,
                    label: section.title,
                    selected: section == selected,
                    onTap: () => onSelect(section),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
