import 'package:clipshare/core/services/transport/file/models/pending_transfer_file.dart';
import 'package:clipshare/features/file_transfer/widgets/send_compose_widgets.dart';
import 'package:clipshare/l10n/l10n.dart';
import 'package:clipshare/shared/extensions/number_extension.dart';
import 'package:clipshare_ui/clipshare_ui.dart';
import 'package:material_ui/material_ui.dart';

/// 待发文件行高下限。
const double _fileRowMinHeight = 36;

/// 待发文件图标容器边长。
const double _fileIconBoxSize = 28;

/// 待发文件区头：标题、文件计数与一键清空按钮。
class PendingFilesHeader extends StatelessWidget {
  final int fileCount;
  final VoidCallback onClear;

  const PendingFilesHeader({
    super.key,
    required this.fileCount,
    required this.onClear,
  });

  @override
  Widget build(BuildContext context) {
    return SendSectionHead(
      text: l10n.sendPendingCount('$fileCount'),
      trailing: CIconButton(
        size: .sm,
        tooltip: l10n.clearPendingFiles,
        onPressed: onClear,
        icon: const Icon(Icons.clear_all_outlined),
      ),
    );
  }
}

/// 待发送文件列表：空态提示或可滚动的文件行清单。
class PendingFileList extends StatelessWidget {
  final List<PendingTransferFile> files;
  final ValueChanged<PendingTransferFile> onRemove;

  /// 空态是否提示拖拽文件；移动端无拖拽实现，改为提示选择文件。
  final bool dragSupported;

  const PendingFileList({
    super.key,
    required this.files,
    required this.onRemove,
    this.dragSupported = true,
  });

  @override
  Widget build(BuildContext context) {
    final sp = context.cSpacings;
    if (files.isEmpty) {
      return PendingFilesEmpty(dragSupported: dragSupported);
    }
    return ListView.builder(
      padding: EdgeInsets.only(top: sp.sp1, bottom: sp.sp2),
      itemCount: files.length,
      itemBuilder: (context, index) {
        final file = files[index];
        return _PendingFileRow(
          file: file,
          onRemove: () => onRemove(file),
        );
      },
    );
  }
}

/// 待发文件空态：桌面提示拖入，移动端提示选择文件。
class PendingFilesEmpty extends StatelessWidget {
  /// 当前平台是否支持拖拽入列。
  final bool dragSupported;

  const PendingFilesEmpty({
    super.key,
    this.dragSupported = true,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final sp = context.cSpacings;
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.upload_file, size: 24, color: colors.faint),
          SizedBox(height: sp.sp2),
          Text(
            dragSupported ? l10n.dragFileToSend : l10n.chooseFileToSend,
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 13, color: colors.faint),
          ),
        ],
      ),
    );
  }
}

/// 单条待发文件：图标容器、名称与大小/类型、移除钮。
class _PendingFileRow extends StatelessWidget {
  final PendingTransferFile file;
  final VoidCallback onRemove;

  const _PendingFileRow({
    required this.file,
    required this.onRemove,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final sp = context.cSpacings;
    final radii = context.cRadii;
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: _fileRowMinHeight),
      child: Row(
        children: [
          Container(
            width: _fileIconBoxSize,
            height: _fileIconBoxSize,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: colors.surface3,
              borderRadius: radii.borderSm,
            ),
            child: Icon(
              file.isDirectory ? Icons.folder_outlined : Icons.file_present_outlined,
              size: 16,
              color: colors.ink,
            ),
          ),
          SizedBox(width: sp.sp2),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  file.fileName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                    height: 1.2,
                    color: colors.ink,
                  ),
                ),
                Text(
                  // 文件夹条目展示类型文案，文件展示大小
                  file.isDirectory ? l10n.folder : file.size.sizeStr,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12,
                    height: 1.2,
                    color: colors.muted,
                  ),
                ),
              ],
            ),
          ),
          CIconButton(
            size: .sm,
            tooltip: l10n.removeFromPendingList,
            onPressed: onRemove,
            icon: const Icon(Icons.close),
          ),
        ],
      ),
    );
  }
}
