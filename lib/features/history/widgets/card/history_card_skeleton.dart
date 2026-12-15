import 'package:clipshare_ui/clipshare_ui.dart';
import 'package:material_ui/material_ui.dart';

/// 历史卡片骨架：外框与真实卡片一致，仅正文与操作区用占位块表示。
class HistoryCardSkeleton extends StatelessWidget {
  const HistoryCardSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    final sp = context.cSpacings;
    return CCard(
      tone: .glass,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              CSkeleton(width: 20, height: 20, borderRadius: BorderRadius.all(Radius.circular(4))),
              SizedBox(width: 8),
              CSkeleton(width: 88, height: 20, borderRadius: BorderRadius.all(Radius.circular(999))),
              Spacer(),
              CSkeleton(width: 24, height: 24, borderRadius: BorderRadius.all(Radius.circular(6))),
            ],
          ),
          SizedBox(height: sp.sp2),
          const CSkeleton(height: 12),
          SizedBox(height: sp.sp1),
          const CSkeleton(width: 148, height: 12),
          const Spacer(),
          const Row(
            children: [
              CSkeleton(width: 84, height: 10),
              Spacer(),
              CSkeleton(width: 40, height: 10),
            ],
          ),
        ],
      ),
    );
  }
}