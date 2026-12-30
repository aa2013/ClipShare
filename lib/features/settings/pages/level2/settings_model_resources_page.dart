import 'package:clipshare/core/services/model_resource/enums/model_resource_id.dart';
import 'package:clipshare/features/settings/enums/settings_section.dart';
import 'package:clipshare/features/settings/pages/settings_section_view_base.dart';
import 'package:clipshare/features/settings/widgets/model_resource_panel.dart';
import 'package:clipshare_ui/clipshare_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// 模型与资源设置分区：以折叠面板列出各外部模型资源及其安装状态。
class SettingsModelResourcesPage extends SettingsSectionView {
  const SettingsModelResourcesPage({super.key, super.embedded}) : super(section: .modelResources);

  @override
  List<Widget> buildCards(BuildContext context, WidgetRef ref) {
    final sp = context.cSpacings;
    const resources = ModelResourceId.values;
    return [
      for (var i = 0; i < resources.length; i++) ...[
        ModelResourcePanel(resource: resources[i]),
        if (i < resources.length - 1) SizedBox(height: sp.sp2),
      ],
    ];
  }

  @override
  List<SettingsSearchItem> buildSearchItems(BuildContext context, WidgetRef ref) {
    return [
      const SettingsSearchItem(
        section: .modelResources,
        searchKeys: [
          .modelResourceJiebaTitle,
          .modelResourceJiebaDescription,
        ],
        searchId: 'modelResource-jieba',
      ),
      const SettingsSearchItem(
        section: .modelResources,
        searchKeys: [
          .modelResourcePpocrTitle,
          .modelResourcePpocrDescription,
        ],
        searchId: 'modelResource-ppocr',
      ),
    ];
  }
}
