import 'package:clipshare_ui/clipshare_ui.dart';
import 'package:material_ui/material_ui.dart';

/// 数据清理卡片的圆角，与设置分区卡片一致。
const double _cardRadius = 8;

/// 数据清理各分类共用的玻璃底卡片。
class DataCleanupCard extends StatelessWidget {
  final Widget child;

  const DataCleanupCard({
    super.key,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return CCard(
      tone: .glass,
      borderRadius: BorderRadius.circular(_cardRadius),
      customPadding: EdgeInsets.all(context.cSpacings.sp3),
      child: child,
    );
  }
}
