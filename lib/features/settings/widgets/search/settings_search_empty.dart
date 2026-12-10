import 'package:clipshare/l10n/l10n.dart';
import 'package:clipshare_ui/clipshare_ui.dart';
import 'package:material_ui/material_ui.dart';

/// 设置搜索无匹配项空态：居中图标 + 提示文字，宽屏与窄屏搜索结果共用。
class SettingsSearchEmpty extends StatelessWidget {
  const SettingsSearchEmpty({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final sp = context.cSpacings;
    return Padding(
      // 窄屏空态紧跟搜索框展示，上下留白与原型一致；宽屏整体居中不受影响。
      padding: EdgeInsets.symmetric(vertical: sp.sp6),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.search_off_rounded,
              size: _emptyIconSize,
              color: colors.faint,
            ),
            SizedBox(height: sp.sp2),
            Text(
              l10n.settingsSearchNoMatch,
              style: TextStyle(fontSize: CTextTheme.fs100, color: colors.faint),
            ),
          ],
        ),
      ),
    );
  }
}

/// 空态图标尺寸，与原型一致。
const double _emptyIconSize = 28;
