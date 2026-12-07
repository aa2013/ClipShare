import 'package:clipshare/core/settings/quick_bar/quick_bar_item_config.dart';
import 'package:clipshare/core/settings/quick_bar/quick_bar_tone.dart';
import 'package:clipshare/features/home/utils/quick_bar_visuals.dart';
import 'package:clipshare/l10n/l10n.dart';
import 'package:clipshare_ui/clipshare_ui.dart';
import 'package:flutter/material.dart';

/// 管理列表行间距，与原型一致。
const double _rowGap = 2;

/// 管理弹窗中的快捷项行：拖拽柄 + 色块 + 名称 + 移除。
class QuickBarManageRow extends StatelessWidget {
  final QuickBarItemConfig item;
  final int index;
  final ValueChanged<QuickBarItemConfig> onChanged;
  final VoidCallback onRemove;

  const QuickBarManageRow({
    super.key,
    required this.item,
    required this.index,
    required this.onChanged,
    required this.onRemove,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final radii = context.cRadii;
    final sp = context.cSpacings;
    final colorArgb = item.colorArgb;
    return Container(
      height: 40,
      margin: const EdgeInsets.only(bottom: _rowGap),
      padding: EdgeInsets.symmetric(horizontal: sp.sp2),
      decoration: BoxDecoration(
        color: colors.stateHover,
        borderRadius: radii.borderSm,
      ),
      child: Row(
        children: [
          ReorderableDragStartListener(
            index: index,
            child: Icon(
              Icons.drag_indicator,
              size: sp.iconSm,
              color: colors.faint,
            ),
          ),
          SizedBox(width: sp.sp2),
          CColorPicker(
            value: item.tone?.name ?? '',
            options: quickBarColorOptions(context, item),
            onChanged: (value) {
              if (value.isEmpty) {
                onChanged(item.withoutColorOverride());
                return;
              }
              final tone = QuickBarTone.parse(value);
              if (tone == null) {
                return;
              }
              onChanged(item.withTone(tone));
            },
            customColor: colorArgb == null ? null : Color(colorArgb),
            onCustomChanged: (color) => onChanged(item.withCustomColor(color.toARGB32())),
            customFallback: quickBarItemDefaultColor(context, item),
            customLabel: l10n.sidebarQuickAccessToneCustom,
          ),
          SizedBox(width: sp.sp2),
          Expanded(
            child: Text(
              quickBarItemLabel(item),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 13, color: colors.ink),
            ),
          ),
          CIconButton(
            size: .sm,
            icon: const Icon(Icons.close),
            tone: CButtonTone.danger,
            tooltip: l10n.sidebarQuickAccessRemove,
            onPressed: onRemove,
          ),
        ],
      ),
    );
  }
}