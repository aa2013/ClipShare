import 'package:clipshare/core/constants/platform_constants.dart';
import 'package:clipshare/features/file_transfer/providers/send_compose_provider.dart';
import 'package:clipshare/features/file_transfer/widgets/pending_file_list.dart';
import 'package:clipshare/features/file_transfer/widgets/send_compose_widgets.dart';
import 'package:clipshare/l10n/l10n.dart';
import 'package:clipshare_ui/clipshare_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// 小屏发送遮罩层：标题 + 设备 chip + 待发文件清单 + 动作行。
///
/// 沿用小屏弹窗窗口的纵向结构（对齐 SendWindow），状态由全局 [sendComposeProvider] 持有。
class SendFilesOverlay extends ConsumerWidget {
  final VoidCallback onPickFiles;
  final VoidCallback onSubmit;

  const SendFilesOverlay({
    super.key,
    required this.onPickFiles,
    required this.onSubmit,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sp = context.cSpacings;
    final compose = ref.watch(sendComposeProvider);
    final composeNotifier = ref.read(sendComposeProvider.notifier);
    final canSubmit = compose.files.isNotEmpty && compose.selectedDevIds.isNotEmpty;
    return Padding(
      padding: EdgeInsets.only(left: sp.sp4, right: sp.sp4, bottom: sp.sp3),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(height: sp.sp3),
          SendSectionHead(text: l10n.sendTo),
          SizedBox(height: sp.sp1),
          const SendDeviceChips(),
          SizedBox(height: sp.sp3),
          PendingFilesHeader(
            fileCount: compose.files.length,
            onClear: composeNotifier.clearFiles,
          ),
          SizedBox(height: sp.sp1),
          Expanded(
            child: PendingFileList(
              files: compose.files,
              onRemove: composeNotifier.removeFile,
              dragSupported: isDesktop,
            ),
          ),
          SizedBox(height: sp.sp2),
          SendComposeActions(
            canSubmit: canSubmit,
            showSubmit: false,
            onChoose: onPickFiles,
            onSubmit: onSubmit,
          ),
        ],
      ),
    );
  }
}
