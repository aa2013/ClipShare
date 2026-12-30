import 'package:clipshare/core/constants/platform_constants.dart';
import 'package:clipshare/core/database/tables/device.dart';
import 'package:clipshare/core/services/device/device_provider.dart';
import 'package:clipshare/core/services/device/local_device_info_provider.dart';
import 'package:clipshare/features/file_transfer/providers/send_compose_provider.dart';
import 'package:clipshare/features/file_transfer/widgets/device_selector.dart';
import 'package:clipshare/features/file_transfer/widgets/pending_file_list.dart';
import 'package:clipshare/l10n/l10n.dart';
import 'package:clipshare/shared/constants/version_constants.dart';
import 'package:clipshare/shared/widgets/base/dialog_footer_row.dart';
import 'package:clipshare_ui/clipshare_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// 发送弹窗面板宽度，与原型 .dialog--send 一致。
const double _dialogMaxWidth = 680;

/// 双列内容区高度，与原型 .pg-send 的 min-height 一致。
const double _contentHeight = 340;

/// 桌面宽屏发送弹窗：标题 + 设备/文件双列卡片 + 底部动作行。
///
/// 状态由全局 [sendComposeProvider] 驱动，本组件只负责展示与回调；
/// 点击遮罩、取消或提交后的关闭动作由宿主接管。
class SendComposeDialog extends ConsumerWidget {
  final VoidCallback onPickFiles;
  final VoidCallback onSubmit;
  final VoidCallback onCancel;

  const SendComposeDialog({
    super.key,
    required this.onPickFiles,
    required this.onSubmit,
    required this.onCancel,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sp = context.cSpacings;
    final compose = ref.watch(sendComposeProvider);
    final composeNotifier = ref.read(sendComposeProvider.notifier);
    final deviceState = ref.watch(deviceProvider).value;
    final localDeviceInfo = ref.watch(localDeviceInfoProvider).value;
    final devices = deviceState != null && localDeviceInfo != null
        ? deviceState.getCompatibleOnlinePairedList(
            selfVersion: localDeviceInfo.appVersion,
            selfMinVersion: minVersion,
          )
        : const <Device>[];
    final canSubmit = compose.files.isNotEmpty && compose.selectedDevIds.isNotEmpty;
    return CDialogPanel(
      title: l10n.sendFiles,
      maxWidth: _dialogMaxWidth,
      insetPadding: EdgeInsets.all(sp.sp5),
      padding: EdgeInsets.all(sp.sp6),
      titleGap: sp.sp2,
      bodyGap: sp.sp3,
      actionsGap: sp.sp5,
      body: SizedBox(
        height: _contentHeight,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: DeviceSelector(
                devices: devices,
                selectedIds: compose.selectedDevIds,
                onToggle: (dev) => composeNotifier.toggleDevice(dev.guid),
                protocolLabelOf: (dev) => deviceState?.registry.getProtocol(dev.guid)?.label,
              ),
            ),
            SizedBox(width: sp.sp3),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  PendingFilesHeader(
                    fileCount: compose.files.length,
                    onClear: composeNotifier.clearFiles,
                  ),
                  SizedBox(height: sp.sp2),
                  Expanded(
                    child: PendingFileList(
                      files: compose.files,
                      onRemove: composeNotifier.removeFile,
                      dragSupported: isDesktop,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      actions: [
        DialogFooterRow(
          leading: [
            CButton(
              label: l10n.chooseFromLocal,
              leading: const Icon(Icons.folder_open),
              tone: CButtonTone.plain,
              onPressed: onPickFiles,
            ),
          ],
          actions: [
            CButton(
              label: l10n.dialogCancelText,
              tone: CButtonTone.plain,
              onPressed: onCancel,
            ),
            CButton(
              label: l10n.joinSendQueue,
              onPressed: canSubmit ? onSubmit : null,
            ),
          ],
        ),
      ],
    );
  }
}
