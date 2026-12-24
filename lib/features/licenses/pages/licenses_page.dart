import 'package:clipshare/features/licenses/constants/licenses.dart';
import 'package:clipshare/features/settings/widgets/card/setting_card.dart';
import 'package:clipshare/features/settings/widgets/card/setting_card_group.dart';
import 'package:clipshare/l10n/l10n.dart';
import 'package:clipshare/shared/extensions/context_extension.dart';
import 'package:clipshare/shared/extensions/string_extension.dart';
import 'package:clipshare/shared/widgets/app_bar_back_button.dart';
import 'package:clipshare/shared/widgets/base/sub_page_header.dart';
import 'package:clipshare_ui/clipshare_ui.dart';
import 'package:material_ui/material_ui.dart';

/// 第三方库许可证列表页，小屏使用 CAppBar，大屏嵌入卡片布局。
class LicensesPage extends StatelessWidget {
  /// 是否作为设置弹窗内二级页展示：由二级页头承担标题与返回，内容不带外层卡片。
  final bool embedded;

  const LicensesPage({
    super.key,
    this.embedded = false,
  });

  @override
  Widget build(BuildContext context) {
    final showAppBar = context.isCompactScreen;
    final list = ListView(
      padding: embedded ? const EdgeInsets.fromLTRB(18, 8, 18, 18) : const EdgeInsets.fromLTRB(8, 12, 8, 12),
      children: [
        SettingCardGroup(
          showHeader: false,
          cardList: [
            for (final item in licenseInfos)
              SettingCard(
                title: Text(item.name),
                description: CChip(label: item.license),
                value: item.url,
                action: (url) {
                  return CIconButton(
                    tooltip: l10n.openLink,
                    onPressed: () => url.askOpenUrl(context),
                    icon: const Icon(
                      Icons.open_in_new_rounded,
                      color: Colors.blueGrey,
                    ),
                  );
                },
              ),
          ],
        ),
        const SizedBox(height: 10),
      ],
    );
    if (embedded) {
      return Column(
        children: [
          SubPageHeader(title: l10n.about),
          Expanded(child: list),
        ],
      );
    }
    if (showAppBar) {
      return Scaffold(
        backgroundColor: Colors.transparent,
        appBar: CAppBar(
          leading: const AppBarBackButton(),
          icon: const Icon(Icons.info_outline),
          title: l10n.about,
        ),
        body: SafeArea(child: list),
      );
    }
    return Card(
      color: context.scaffoldBackgroundColor,
      elevation: 0,
      margin: const EdgeInsets.all(8),
      child: list,
    );
  }
}
