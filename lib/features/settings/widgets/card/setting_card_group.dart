import 'package:clipshare_ui/clipshare_ui.dart';
import 'package:cupertino_ui/cupertino_ui.dart';

import 'setting_entry.dart';
import 'setting_header.dart';

class SettingCardGroup extends StatelessWidget {
  final String? groupName;
  final Icon? icon;
  final List<SettingEntry> cardList;
  final double radius;
  final Widget Function(BuildContext context)? headerBuilder;
  final bool showHeader;

  const SettingCardGroup({
    super.key,
    this.groupName,
    this.icon,
    required this.cardList,
    this.radius = 8.0,
    this.headerBuilder,
    this.showHeader = true,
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
          padding: CCardPadding.sm,
          borderRadius: BorderRadius.circular(radius),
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
