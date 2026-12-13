import 'package:clipshare/features/settings/enums/settings_section.dart';
import 'package:clipshare/features/settings/utils/settings_layout.dart';
import 'package:clipshare/features/settings/widgets/card/setting_group_label.dart';
import 'package:clipshare/features/settings/widgets/card/setting_search_highlight_scope.dart';
import 'package:clipshare/features/settings/widgets/general/settings_general_content.dart';
import 'package:clipshare/l10n/l10n_provider.dart';
import 'package:clipshare_ui/clipshare_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// 宽屏「通用」导航页
class SettingsGeneralPage extends ConsumerWidget {
  /// 权限提示行等跳转分区。
  final ValueChanged<SettingsSection> onSectionTap;

  /// 搜索命中通用页设置行时的定位 id。
  final String? highlightedSearchId;

  const SettingsGeneralPage({
    super.key,
    required this.onSectionTap,
    this.highlightedSearchId,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(appLocalizationsProvider);
    final sp = context.cSpacings;
    return SafeArea(
      child: ListView(
        padding: SettingsLayout.contentPadding,
        children: [
          SettingGroupLabel(text: SettingsSection.general.title),
          SizedBox(height: sp.sp3),
          SettingSearchHighlightScope(
            searchId: highlightedSearchId,
            child: SettingsGeneralContent(onSectionTap: onSectionTap),
          ),
        ],
      ),
    );
  }
}
