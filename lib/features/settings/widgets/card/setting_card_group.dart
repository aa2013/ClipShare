import 'package:clipshare_ui/clipshare_ui.dart';
import 'package:cupertino_ui/cupertino_ui.dart';

import 'setting_entry.dart';
import 'setting_header.dart';

class SettingCardGroup extends StatelessWidget {
  final String? groupName;
  final IconData? icon;
  final List<SettingEntry> cardList;

  /// 分组卡片圆角；为 null 时与一级设置卡共用 `cRadii.borderLg`。
  final double? radius;

  final Widget Function(BuildContext context)? headerBuilder;
  final bool showHeader;
  final EdgeInsets? cardPadding;

  const SettingCardGroup({
    super.key,
    this.groupName,
    this.icon,
    required this.cardList,
    this.radius,
    this.headerBuilder,
    this.showHeader = true,
    this.cardPadding,
  });

  @override
  Widget build(BuildContext context) {
    assert(() {
      if (showHeader && headerBuilder == null) {
        return groupName != null && icon != null;
      }
      return true;
    }());
    final showList = cardList.where((card) => card.visible).toList();
    if (showList.isEmpty) {
      return const SizedBox.shrink();
    }
    final sp = context.cSpacings;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (showHeader)
          headerBuilder == null ? SettingHeader(title: groupName!, icon: icon!) : headerBuilder!.call(context),
        CCard(
          tone: .glass,
          // 行自带 CListRow 内边距；卡片四周再留 sp1，让行悬浮态与圆角保持间距。
          customPadding: cardPadding ?? EdgeInsets.all(sp.sp1),
          borderRadius: BorderRadius.circular(radius ?? context.cRadii.lg),
          child: Column(
            spacing: sp.sp1,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final card in showList) card.buildEntry(),
            ],
          ),
        ),
      ],
    );
  }
}
