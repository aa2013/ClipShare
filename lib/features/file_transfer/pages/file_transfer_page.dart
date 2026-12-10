import 'package:clipshare/core/services/transport/file/enums/file_transfer_direction.dart';
import 'package:clipshare/core/services/transport/file/file_transfer_provider.dart';
import 'package:clipshare/core/services/transport/file/models/file_transfer_task.dart';
import 'package:clipshare/features/file_transfer/providers/send_compose_provider.dart';
import 'package:clipshare/features/file_transfer/utils/pending_file_resolver.dart';
import 'package:clipshare/features/file_transfer/utils/transfer_task_display.dart';
import 'package:clipshare/features/file_transfer/widgets/file_history_list.dart';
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

/// 文件传输页（小屏）：历史记录、接收进度、发送进度三个 Tab。
/// 宽屏不设此页，传输进度由底栏传输弹层与队列弹窗承载。
class FileTransferPage extends ConsumerStatefulWidget {
  const FileTransferPage({super.key});

  @override
  ConsumerState<FileTransferPage> createState() => _FileTransferPageState();
}

class _FileTransferPageState extends ConsumerState<FileTransferPage> with SingleTickerProviderStateMixin {
  static const _historyTabIndex = 0;
  static const _receiveTabIndex = 1;
  static const _sendTabIndex = 2;

  late final TabController _tabController;
  int? _observedTabIndex;
  var _historySelectMode = false;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _tabController.animation!.addListener(_handleTabAnimated);
  }

  @override
  void dispose() {
    _tabController.animation!.removeListener(_handleTabAnimated);
    _tabController.dispose();
    super.dispose();
  }

  void _handleTabAnimated() {
    final index = _tabController.animation!.value.round();
    if (_observedTabIndex == index) {
      return;
    }
    setState(() => _observedTabIndex = index);
  }

  /// 当前 Tab 对应的传输方向；历史 Tab 为 null
  FileTransferDirection? get _currentDirection {
    switch (_observedTabIndex ?? _historyTabIndex) {
      case _receiveTabIndex:
        return .receive;
      case _sendTabIndex:
        return .send;
      default:
        return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final compose = ref.watch(sendComposeProvider);
    final currentDirection = _currentDirection;
    final transferTasks = ref.watch(fileTransferProvider);
    final showClearFab =
        currentDirection != null &&
        transferTasks.any(
          (task) => task.direction == currentDirection && (task.state == .canceled || task.state == .error),
        );
    final board = ref.read(fileTransferProvider.notifier);
    final showAddFab = !compose.overlayVisible && compose.files.isEmpty && !_historySelectMode;
    // 小屏悬浮导航叠在内容之上，右下角悬浮操作列抬到导航上方
    final fabBottom = context.isCompactScreen ? context.compactNavContentInset : 50.0;
    return Stack(
      children: [
        Column(
          children: [
            TabBar(
              controller: _tabController,
              dividerHeight: 0,
              tabs: [
                _buildTab(l10n.syncingFilePageHistoryTabText, Icons.history),
                _buildTab(l10n.syncingFilePageReceiveTabText, Icons.file_download),
                _buildTab(l10n.syncingFilePageSendTabText, Icons.upload),
              ],
            ),
            Expanded(
              child: TabBarView(
                controller: _tabController,
                children: [
                  FileHistoryList(
                    onSelectModeChanged: (selectMode) {
                      setState(() => _historySelectMode = selectMode);
                    },
                  ),
                  _buildTransferTab(.receive),
                  _buildTransferTab(.send),
                ],
              ),
            ),
          ],
        ),
        //右下角悬浮操作列：清除记录 + 添加文件（同列右对齐，避免重叠）
        Positioned(
          right: 40,
          bottom: fabBottom,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              if (showClearFab)
                Container(
                  margin: const EdgeInsets.only(right: 5),
                  child: CTooltip(
                    message: l10n.clearFailedTransfers,
                    child: FloatingActionButton(
                      onPressed: () => board.clearFailed(currentDirection),
                      child: const Icon(Icons.clear_all_outlined),
                    ),
                  ),
                ),
              Visibility(
                visible: showAddFab,
                child: CTooltip(
                  message: l10n.addFilesFromSystem,
                  child: FloatingActionButton(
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

  Widget _buildTab(String text, IconData icon) {
    return Tab(
      child: IntrinsicWidth(
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(text),
            const SizedBox(width: 5),
            Icon(icon, size: 18),
          ],
        ),
      ),
    );
  }

  /// 构建发送/接收进度 Tab：按顶层目录分组折叠展示，散文件平铺
  Widget _buildTransferTab(FileTransferDirection direction) {
    final tasks = ref.watch(fileTransferProvider).where((task) => task.direction == direction).toList();
    final groups = <String, List<FileTransferTask>>{};
    final looseTasks = <FileTransferTask>[];
    for (final task in tasks) {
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
    // 小屏悬浮导航叠在内容之上，列表底部留出可滚到导航上方的空间
    final bottomInset = context.isCompactScreen ? context.compactNavContentInset : 0.0;
    return Visibility(
      visible: tasks.isNotEmpty,
      replacement: Center(child: CEmpty(text: l10n.emptyData)),
      child: ListView(
        padding: EdgeInsets.fromLTRB(5, 5, 5, 5 + bottomInset),
        children: [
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
        ],
      ),
    );
  }
}
