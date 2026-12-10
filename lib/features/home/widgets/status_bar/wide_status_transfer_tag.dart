import 'package:clipshare_ui/clipshare_ui.dart';
import 'package:material_ui/material_ui.dart';

/// 底栏文件传输状态卡：常驻展示传输清单中的任务数。
class WideStatusTransferTag extends StatelessWidget {
  /// 传输清单中的任务数；与传输弹层共用同一数据源。
  final int count;

  const WideStatusTransferTag({super.key, required this.count});

  @override
  Widget build(BuildContext context) {
    return CStatusTag(
      count: count,
      icon: const Icon(Icons.swap_vert),
    );
  }
}
