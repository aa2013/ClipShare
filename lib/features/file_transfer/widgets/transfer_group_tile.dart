import 'package:clipshare/core/services/transport/file/models/file_transfer_task.dart';
import 'package:clipshare/features/file_transfer/widgets/transfer_row_container.dart';
import 'package:clipshare/features/file_transfer/widgets/transfer_task_card.dart';
import 'package:clipshare/l10n/l10n.dart';
import 'package:clipshare/shared/extensions/number_extension.dart';
import 'package:clipshare_ui/clipshare_ui.dart';
import 'package:material_ui/material_ui.dart';

class _FolderNode {
  final List<FileTransferTask> files = [];
  final Map<String, _FolderNode> children = {};

  List<FileTransferTask> collectTasks() {
    return [
      ...files,
      for (final child in children.values) ...child.collectTasks(),
    ];
  }

  /// 子树聚合大小与进度
  int get totalSize => collectTasks().fold(0, (prev, task) => prev + task.totalSize);

  int get transferredSum => collectTasks().fold(0, (prev, task) => prev + task.transferredBytes);

  bool get hasError => collectTasks().any((task) => task.state == .error);

  bool get hasCancellable => collectTasks().any((task) => task.cancellable);
}

/// 依据组内任务的协议文件名构建文件夹树，[groupKey] 为顶层目录前缀
_FolderNode _buildFolderTree(List<FileTransferTask> tasks, String groupKey) {
  final root = _FolderNode();
  for (final task in tasks) {
    var relative = task.fileName;
    if (groupKey.isNotEmpty && task.fileName.startsWith('$groupKey/')) {
      relative = task.fileName.substring(groupKey.length + 1);
    }
    final segments = relative.split('/');
    var node = root;
    for (var i = 0; i < segments.length - 1; i++) {
      node = node.children.putIfAbsent(segments[i], () => _FolderNode());
    }
    node.files.add(task);
  }
  return root;
}

/// 文件夹分组行：默认折叠展示聚合进度，展开后按层级渲染文件与子文件夹，
/// 子文件夹可继续展开，组内任意层级均可终止
class TransferGroupTile extends StatefulWidget {
  /// 组内任务（同设备同顶层目录），至少一个
  final List<FileTransferTask> tasks;

  /// 组级终止回调
  final VoidCallback? onCancelGroup;

  /// 单文件终止回调
  final ValueChanged<FileTransferTask>? onTaskCancel;

  const TransferGroupTile({
    super.key,
    required this.tasks,
    this.onCancelGroup,
    this.onTaskCancel,
  });

  @override
  State<TransferGroupTile> createState() => _TransferGroupTileState();
}

class _TransferGroupTileState extends State<TransferGroupTile> {
  var _expanded = false;

  FileTransferTask get _first => widget.tasks.first;

  @override
  Widget build(BuildContext context) {
    final groupKey = _first.groupKey ?? '';
    final root = _buildFolderTree(widget.tasks, groupKey);
    final totalSize = root.totalSize;
    final transferredSum = root.transferredSum;
    final cancellable = widget.tasks.any((task) => task.cancellable);
    return TransferRowContainer(
      onTap: () => setState(() => _expanded = !_expanded),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Icon(
                Icons.folder_outlined,
                size: 18,
                color: Colors.blueGrey,
              ),
              SizedBox(width: context.cSpacings.sp2),
              Expanded(
                child: Text(
                  groupKey,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                    height: 1.2,
                  ),
                ),
              ),
              if (cancellable && widget.onCancelGroup != null)
                CIconButton(
                  size: .sm,
                  tooltip: l10n.stop,
                  onPressed: widget.onCancelGroup,
                  icon: const Icon(Icons.stop_rounded),
                ),
              Icon(
                _expanded ? Icons.expand_less : Icons.expand_more,
                size: 18,
              ),
            ],
          ),
          SizedBox(height: context.cSpacings.sp1),
          CXferBar(
            value: totalSize <= 0 ? 0 : transferredSum / totalSize * 100,
            left: '${transferredSum.sizeStr} / ${totalSize.sizeStr}',
            right: '${_settledCount(widget.tasks)}/${widget.tasks.length}',
            error: root.hasError,
          ),
          if (_expanded) ...[
            SizedBox(height: context.cSpacings.sp2),
            _FolderChildren(
              node: root,
              displayPrefix: groupKey,
              onTaskCancel: widget.onTaskCancel,
            ),
          ],
        ],
      ),
    );
  }
}

/// 已结束（完成/取消/失败）的任务数，分组与子文件夹共用
int _settledCount(List<FileTransferTask> tasks) {
  return tasks.where((task) => task.state != .pending && task.state != .transferring).length;
}

class _FolderChildren extends StatelessWidget {
  final _FolderNode node;

  /// 展示名剔除的路径前缀（逐层累加）
  final String displayPrefix;
  final ValueChanged<FileTransferTask>? onTaskCancel;

  const _FolderChildren({
    required this.node,
    required this.displayPrefix,
    this.onTaskCancel,
  });

  @override
  Widget build(BuildContext context) {
    final childEntries = node.children.entries.toList()..sort((a, b) => a.key.compareTo(b.key));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // 子文件夹优先于同级文件，与顶层列表的「文件夹在前」保持一致
        for (final entry in childEntries)
          _SubFolderTile(
            name: entry.key,
            node: entry.value,
            displayPrefix: '$displayPrefix/${entry.key}',
            onTaskCancel: onTaskCancel,
          ),
        for (final task in node.files)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: TransferTaskCard(
              task: task,
              displayPrefix: displayPrefix,
              tinted: false,
              onCancel: onTaskCancel == null ? null : () => onTaskCancel!(task),
            ),
          ),
      ],
    );
  }
}

class _SubFolderTile extends StatefulWidget {
  final String name;
  final _FolderNode node;

  /// 展示名剔除的路径前缀（逐层累加）
  final String displayPrefix;
  final ValueChanged<FileTransferTask>? onTaskCancel;

  const _SubFolderTile({
    required this.name,
    required this.node,
    required this.displayPrefix,
    this.onTaskCancel,
  });

  @override
  State<_SubFolderTile> createState() => _SubFolderTileState();
}

class _SubFolderTileState extends State<_SubFolderTile> {
  var _expanded = false;

  @override
  Widget build(BuildContext context) {
    final sp = context.cSpacings;
    final node = widget.node;
    final subtreeTasks = node.collectTasks();
    final cancellable = subtreeTasks.any((task) => task.cancellable);
    final totalSize = node.totalSize;
    final transferredSum = node.transferredSum;
    return Padding(
      padding: EdgeInsets.only(left: sp.sp3, bottom: sp.sp2),
      child: TransferRowContainer(
        tinted: false,
        onTap: () => setState(() => _expanded = !_expanded),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                const Icon(
                  Icons.folder_outlined,
                  size: 16,
                  color: Colors.blueGrey,
                ),
                SizedBox(width: sp.sp2),
                Expanded(
                  child: Text(
                    widget.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                      height: 1.2,
                    ),
                  ),
                ),
                if (cancellable && widget.onTaskCancel != null)
                  CIconButton(
                    size: .sm,
                    tooltip: l10n.stop,
                    onPressed: () {
                      for (final task in subtreeTasks) {
                        if (task.cancellable) {
                          widget.onTaskCancel!(task);
                        }
                      }
                    },
                    icon: const Icon(Icons.stop_rounded, size: 16),
                  ),
                Icon(
                  _expanded ? Icons.expand_less : Icons.expand_more,
                  size: 16,
                ),
              ],
            ),
            SizedBox(height: sp.sp1),
            CXferBar(
              value: totalSize <= 0 ? 0 : transferredSum / totalSize * 100,
              left: '${transferredSum.sizeStr} / ${totalSize.sizeStr}',
              right: '${_settledCount(subtreeTasks)}/${subtreeTasks.length}',
              error: node.hasError,
            ),
            if (_expanded) ...[
              SizedBox(height: sp.sp2),
              _FolderChildren(
                node: node,
                displayPrefix: widget.displayPrefix,
                onTaskCancel: widget.onTaskCancel,
              ),
            ],
          ],
        ),
      ),
    );
  }
}
