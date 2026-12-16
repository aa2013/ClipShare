import 'package:clipshare/l10n/l10n.dart';
import 'package:clipshare/shared/widgets/app_bar_back_button.dart';
import 'package:clipshare_ui/clipshare_ui.dart';
import 'package:material_ui/material_ui.dart';

/// 历史定位态头部：返回、标题与可选多选入口。
class HistoryLocatorHeader extends StatelessWidget {
  final VoidCallback onBack;
  final bool selectionEnabled;
  final VoidCallback onToggleSelection;

  const HistoryLocatorHeader({
    super.key,
    required this.onBack,
    required this.selectionEnabled,
    required this.onToggleSelection,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final sp = context.cSpacings;
    return Row(
      spacing: sp.sp2,
      children: [
        AppBarBackButton(onPressed: onBack),
        Text(
          l10n.historyLocateTitle,
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w600,
            color: colors.ink,
          ),
        ),
        const Spacer(),
        CIconButton(
          size: .sm,
          icon: const Icon(Icons.checklist),
          tooltip: l10n.multiSelect,
          selected: selectionEnabled,
          onPressed: onToggleSelection,
        ),
      ],
    );
  }
}