import 'package:clipshare/features/settings/enums/settings_section.dart';
import 'package:clipshare/features/settings/utils/settings_layout.dart';
import 'package:clipshare/features/settings/widgets/card/setting_group_label.dart';
import 'package:clipshare/features/settings/widgets/general/settings_general_content.dart';
import 'package:clipshare/l10n/l10n_provider.dart';
import 'package:clipshare_ui/clipshare_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// 宽屏「通用」导航页
class SettingsGeneralPage extends ConsumerWidget {
  /// 权限提示行跳转分区。
  final ValueChanged<SettingsSection> onSectionTap;

  const SettingsGeneralPage({
    super.key,
    required this.onSectionTap,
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
          SettingsGeneralContent(onSectionTap: onSectionTap),
        ],
      ),
    );
  }
}
