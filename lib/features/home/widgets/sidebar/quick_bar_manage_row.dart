import 'package:clipshare/core/settings/quick_bar/quick_bar_item_config.dart';
import 'package:clipshare/core/settings/quick_bar/quick_bar_tone.dart';
import 'package:clipshare/features/home/utils/quick_bar_visuals.dart';
import 'package:clipshare/l10n/l10n.dart';
import 'package:clipshare_ui/clipshare_ui.dart';
import 'package:material_ui/material_ui.dart';

/// 管理列表行间距，与原型一致。
const double _rowGap = 2;

/// 行底纹取 [AppColors.selectionTint] 的稀释比例：面板本身是蓝紫渐变，
/// 中性灰叠上去会显脏；稀释后是与选择弹窗选中行同族的淡蓝常驻底，
/// 既有标签感又不至于五行全是实色蓝。
const double _rowTintAlpha = 0.55;

/// hover 时的稀释比例，比常驻底深一档，与设计稿的行加深一致。
const double _rowHoverTintAlpha = 0.78;

/// 管理弹窗中的快捷项行：拖拽柄 + 色块 + 名称 + 移除。
class QuickBarManageRow extends StatefulWidget {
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
  State<QuickBarManageRow> createState() => _QuickBarManageRowState();
}

class _QuickBarManageRowState extends State<QuickBarManageRow> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final radii = context.cRadii;
    final sp = context.cSpacings;
    final motion = context.cMotion;
    final item = widget.item;
    final colorArgb = item.colorArgb;
    final rowColor = colors.selectionTint.withValues(
      alpha: _hovered ? _rowHoverTintAlpha : _rowTintAlpha,
    );
    return MouseRegion(
      onEnter: (_) {
        if (mounted) {
          setState(() => _hovered = true);
        }
      },
      onExit: (_) {
        if (mounted) {
          setState(() => _hovered = false);
        }
      },
      child: AnimatedContainer(
        duration: motion.micro,
        curve: motion.ease,
        height: 40,
        margin: const EdgeInsets.only(bottom: _rowGap),
        padding: EdgeInsets.symmetric(horizontal: sp.sp2),
        decoration: BoxDecoration(
          color: rowColor,
          borderRadius: radii.borderSm,
        ),
        child: Row(
          children: [
            ReorderableDragStartListener(
              index: widget.index,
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
                  widget.onChanged(item.withoutColorOverride());
                  return;
                }
                final QuickBarTone? tone = .parse(value);
                if (tone == null) {
                  return;
                }
                widget.onChanged(item.withTone(tone));
              },
              customColor: colorArgb == null ? null : Color(colorArgb),
              onCustomChanged: (color) =>
                  widget.onChanged(item.withCustomColor(color.toARGB32())),
              customFallback: quickBarItemDefaultColor(context, item),
              customLabel: l10n.sidebarQuickAccessToneCustom,
              customDialogTitle: l10n.sidebarQuickAccessColorPickerTitle,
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
              onPressed: widget.onRemove,
            ),
          ],
        ),
      ),
    );
  }
}