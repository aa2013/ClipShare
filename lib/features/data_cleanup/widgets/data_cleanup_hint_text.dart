import 'package:clipshare_ui/clipshare_ui.dart';
import 'package:material_ui/material_ui.dart';

/// 数据清理卡片内的辅助说明文字：小号弱化色，行高压紧以便与控件对齐。
class DataCleanupHintText extends StatelessWidget {
  final String text;

  const DataCleanupHintText(this.text, {super.key});

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: TextStyle(
        fontSize: CTextTheme.fs100,
        height: CTextTheme.lhTight,
        color: context.appColors.muted,
      ),
    );
  }
}
