import 'package:clipshare/shared/extensions/context_extension.dart';
import 'package:clipshare_ui/clipshare_ui.dart';
import 'package:material_ui/material_ui.dart';

/// 历史内容编辑框：铺满父级的多行输入，供详情抽屉编辑态与小屏修改内容页共用。
class HistoryContentEditor extends StatelessWidget {
  const HistoryContentEditor({
    super.key,
    required this.controller,
  });

  final TextEditingController controller;

  @override
  Widget build(BuildContext context) {
    final theme = context.currentTheme;
    final colors = context.appColors;
    final radii = context.cRadii;
    final sp = context.cSpacings;
    final border = OutlineInputBorder(
      borderRadius: radii.borderMd,
      borderSide: BorderSide.none,
    );
    return CTextField(
      controller: controller,
      textAlignVertical: TextAlignVertical.top,
      textAlign: TextAlign.left,
      expands: true,
      maxLines: null,
      style: theme.textTheme.bodyMedium?.copyWith(color: colors.ink),
      decoration: InputDecoration(
        filled: true,
        fillColor: colors.panelFill,
        border: border,
        enabledBorder: border,
        focusedBorder: OutlineInputBorder(
          borderRadius: radii.borderMd,
          borderSide: BorderSide(color: colors.brand, width: 1.5),
        ),
        contentPadding: EdgeInsets.all(sp.sp3),
      ),
    );
  }
}
