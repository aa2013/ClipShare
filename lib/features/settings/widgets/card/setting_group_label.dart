import 'package:clipshare_ui/clipshare_ui.dart';
import 'package:flutter/widgets.dart';

/// 设置分组标题：右侧内容顶部的轻量说明文字。
class SettingGroupLabel extends StatelessWidget {
  final String text;
  final EdgeInsetsGeometry? padding;

  const SettingGroupLabel({
    super.key,
    required this.text,
    this.padding,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    return Padding(
      padding: padding ?? EdgeInsets.symmetric(horizontal: context.cSpacings.sp2),
      child: Text(
        text,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(fontSize: CTextTheme.fs100, color: colors.muted),
      ),
    );
  }
}
