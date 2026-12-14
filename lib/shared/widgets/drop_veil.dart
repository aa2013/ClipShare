import 'package:clipshare/l10n/l10n.dart';
import 'package:clipshare_ui/clipshare_ui.dart';
import 'package:material_ui/material_ui.dart';

/// 拖入文件的提示层：铺满内容区的玻璃面板，悬停期间由调用方展示，松手后由调用方收起。
class DropVeil extends StatelessWidget {
  const DropVeil({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final radii = context.cRadii;
    final sp = context.cSpacings;
    return IgnorePointer(
      child: Padding(
        padding: EdgeInsets.all(sp.sp3),
        child: CGlassSurface(
          borderRadius: radii.borderOverlay,
          child: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.upload_file, size: 24, color: colors.brand),
                SizedBox(height: sp.sp1),
                Text(
                  l10n.dropToSend,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: colors.ink,
                  ),
                ),
                Text(
                  l10n.dropMultipleHint,
                  style: TextStyle(fontSize: 10, color: colors.muted),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
