import 'package:clipshare/core/services/transport/file/enums/file_transfer_direction.dart';
import 'package:clipshare/core/services/transport/file/file_transfer_provider.dart';
import 'package:clipshare/core/services/transport/file/models/file_transfer_task.dart';
import 'package:clipshare/features/file_transfer/providers/send_compose_provider.dart';
import 'package:clipshare/features/file_transfer/utils/pending_file_resolver.dart';
import 'package:clipshare/features/file_transfer/utils/transfer_task_display.dart';
import 'package:clipshare/features/file_transfer/widgets/transfer_group_tile.dart';
import 'package:clipshare/features/file_transfer/widgets/transfer_task_card.dart';
import 'package:clipshare/l10n/l10n.dart';
import 'package:clipshare/shared/extensions/context_extension.dart';
import 'package:clipshare/shared/utils/file_util.dart';
import 'package:clipshare/shared/utils/toast.dart';
import 'package:clipshare_ui/clipshare_ui.dart';
import 'package:desktop_drop/desktop_drop.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

// todo 以下发送入口暂未接入，待基础链路跑通后再补：
// 多窗口文件发送（multi_window_channel_method_call.dart 的 MultiWindowMethod.syncFiles）
// 说明：首页整窗拖拽与 Android 系统分享/打开文件入口已接入（home_page.dart 的 DropTarget、external_file_entry_provider.dart）

/// 文件传输页（小屏）：发送 / 接收两向分段切换，各向按顶层目录分组展示队列。
/// 宽屏不设此页，传输进度由底栏传输弹层与队列弹窗承载。
class FileTransferPage extends ConsumerStatefulWidget {
  const FileTransferPage({super.key});

  @override
  ConsumerState<FileTransferPage> createState() => _FileTransferPageState();
}

class _FileTransferPageState extends ConsumerState<FileTransferPage> {
  /// 分段索引：0 = 发送，1 = 接收；默认落在发送向。
  static const _sendSegmentIndex = 0;

  var _segmentIndex = _sendSegmentIndex;

  /// 当前分段对应的传输方向
  FileTransferDirection get _direction => _segmentIndex == _sendSegmentIndex ? .send : .receive;

  @override
  Widget build(BuildContext context) {
    final sp = context.cSpacings;
    final compose = ref.watch(sendComposeProvider);
    final tasks = ref.watch(fileTransferProvider);
    final direction = _direction;
    final showClearFab = tasks.any(
      (task) => task.direction == direction && (task.state == .canceled || task.state == .error),
    );
    final showAddFab = !compose.overlayVisible && compose.files.isEmpty;
    final board = ref.read(fileTransferProvider.notifier);
    // 小屏悬浮导航叠在内容之上，列表与悬浮操作列都抬到导航上方
    final navInset = context.compactNavContentInset;
    return Stack(
      children: [
        Column(
          children: [
            // 分段控件靠左、宽度随文案自适应；Align 撑满整行避免被 Column 居中，
            // 内层横向滚动兜底窄屏与长翻译，不换行不溢出。
            Padding(
              padding: EdgeInsets.fromLTRB(sp.sp4, sp.sp2, sp.sp4, sp.sp3),
              child: Align(
                alignment: Alignment.centerLeft,
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: CSeg.fromStrings(
                    selectedIndex: _segmentIndex,
                    options: [
                      l10n.transferQueueSendTab(_countOf(tasks, .send)),
                      l10n.transferQueueReceiveTab(_countOf(tasks, .receive)),
                    ],
                    onChanged: (index) => setState(() => _segmentIndex = index),
                  ),
                ),
              ),
            ),
            Expanded(child: _buildTransferList(tasks, direction, navInset)),
          ],
        ),
        //右下角悬浮操作列：清除记录 + 添加文件（同列右对齐，避免重叠）
        Positioned(
          right: sp.sp4,
          bottom: navInset,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              if (showClearFab)
                Container(
                  margin: EdgeInsets.only(right: sp.sp2),
                  child: CTooltip(
                    message: l10n.clearFailedTransfers,
                    child: FloatingActionButton(
                      // 首页壳内多处 FAB 常驻同一路由，关闭 Hero tag 避免同 tag 断言。
                      heroTag: null,
                      onPressed: () => board.clearFailed(direction),
                      child: const Icon(Icons.clear_all_outlined),
                    ),
                  ),
                ),
              Visibility(
                visible: showAddFab,
                child: CTooltip(
                  message: l10n.addFilesFromSystem,
                  child: FloatingActionButton(
                    heroTag: null,
                    onPressed: _pickFiles,
                    child: const Icon(Icons.add),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  /// 指定方向的任务数量，供分段文案展示计数
  int _countOf(List<FileTransferTask> tasks, FileTransferDirection direction) {
    return tasks.where((task) => task.direction == direction).length;
  }

  /// 构建指定方向的队列：文件夹按顶层目录折叠，散文件平铺
  Widget _buildTransferList(
    List<FileTransferTask> tasks,
    FileTransferDirection direction,
    double navInset,
  ) {
    final sp = context.cSpacings;
    final padding = EdgeInsets.fromLTRB(sp.sp4, 0, sp.sp4, sp.sp4 + navInset);
    final directionTasks = tasks.where((task) => task.direction == direction).toList();
    if (directionTasks.isEmpty) {
      return ListView(
        padding: padding,
        children: [
          CEmpty(
            text: l10n.noActiveTransfers,
            padding: EdgeInsets.symmetric(vertical: sp.sp6),
          ),
        ],
      );
    }
    final groups = <String, List<FileTransferTask>>{};
    final looseTasks = <FileTransferTask>[];
    for (final task in directionTasks) {
      final groupKey = task.groupKey;
      if (groupKey == null) {
        looseTasks.add(task);
      } else {
        groups.putIfAbsent('${task.devId}:$groupKey', () => []).add(task);
      }
    }
    final groupEntries = groups.values.toList()..sort((a, b) => compareTransferTask(a.first, b.first));
    looseTasks.sort(compareTransferTask);
    final board = ref.read(fileTransferProvider.notifier);
    final rows = <Widget>[
      for (final group in groupEntries)
        TransferGroupTile(
          tasks: group,
          onCancelGroup: () => board.cancelGroup(direction, group.first.devId, group.first.groupKey!),
          onTaskCancel: (task) => board.cancelTask(task.id),
        ),
      for (final task in looseTasks)
        TransferTaskCard(
          task: task,
          onCancel: () => board.cancelTask(task.id),
        ),
    ];
    return ListView.separated(
      padding: padding,
      itemCount: rows.length,
      separatorBuilder: (context, index) => SizedBox(height: sp.sp3),
      itemBuilder: (context, index) => rows[index],
    );
  }

  /// 选择文件加入待发列表并打开遮罩
  Future<void> _pickFiles() async {
    final picked = await FileUtil.pickFiles();
    final items = picked.where((f) => f.path != null).map((f) => DropItemFile(f.path!)).toList();
    final result = await resolvePendingFiles(items);
    if (!mounted) {
      return;
    }
    if (result.failedCount > 0) {
      toast.warn(context, l10n.failedToLoad);
    }
    if (result.files.isEmpty) {
      return;
    }
    final compose = ref.read(sendComposeProvider.notifier);
    compose.addFiles(result.files);
    compose.openOverlay();
  }
}
