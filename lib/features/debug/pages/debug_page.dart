import 'package:clipshare/core/constants/platform_constants.dart';
import 'package:clipshare/core/database/tables/history.dart';
import 'package:clipshare/core/database/tables/operation_record.dart';
import 'package:clipshare/core/extensions/ref_extension.dart';
import 'package:clipshare/core/platform/desktop/window/popup_window/popup_windows_provider.dart';
import 'package:clipshare/core/runtime/snowflake/id_provider.dart';
import 'package:clipshare/core/services/device/device_provider.dart';
import 'package:clipshare/core/services/device/local_device_info_provider.dart';
import 'package:clipshare/core/services/history/history_event.dart';
import 'package:clipshare/core/services/history/history_recorder_provider.dart';
import 'package:clipshare/core/services/transport/socket/session/session_provider.dart';
import 'package:clipshare/shared/enums/history_content_type.dart';
import 'package:clipshare/shared/models/dialog_actions.dart';
import 'package:clipshare/shared/utils/dialog.dart';
import 'package:clipshare_ui/clipshare_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// 调试页：仅 debug 构建可见，用于手动验证各类组件与弹窗。
class DebugPage extends ConsumerStatefulWidget {
  const DebugPage({super.key});

  @override
  ConsumerState<DebugPage> createState() => _DebugPageState();
}

class _DebugPageState extends ConsumerState<DebugPage> {
  /// 调试触发的历史记录条数。
  static const _triggerRecordCount = 10000;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CButton(
              onPressed: () => _openFrame(
                context,
                footer: const Text('底部说明文字，可与按钮共存'),
                actions: _buildActions(),
              ),
              leading: const Icon(Icons.crop_free),
              label: '通用弹窗边框（默认尺寸 + footer/actions）',
            ),
            const SizedBox(height: 12),
            CButton(
              onPressed: () => _openFrame(
                context,
                width: 600,
                height: 500,
                dismissible: false,
                showCloseButton: false,
                actions: _buildActions(),
              ),
              leading: const Icon(Icons.aspect_ratio),
              label: '自定义尺寸 / 禁止空白关闭 / 隐藏关闭按钮',
            ),
            const SizedBox(height: 12),
            CButton(
              onPressed: () => _openTips(context),
              leading: const Icon(Icons.info_outline),
              label: '最简提示弹窗（仅通用过渡层）',
            ),
            const SizedBox(height: 12),
            CButton(
              onPressed: _clearAllDevices,
              leading: const Icon(Icons.delete_forever),
              label: '清除所有设备',
            ),
            const SizedBox(height: 12),
            CButton(
              onPressed: _triggerRecords,
              leading: const Icon(Icons.playlist_add),
              label: '触发$_triggerRecordCount条记录',
            ),
            const SizedBox(height: 12),
            CButton(
              onPressed: _requestMissingData,
              leading: const Icon(Icons.sync),
              label: '触发补数请求',
            ),

            if (isDesktop) const SizedBox(height: 12),
            if (isDesktop)
              CButton(
                onPressed: _toggleHistoryWindow,
                leading: const Icon(Icons.history),
                label: '打开历史记录窗口',
              ),
            if (isDesktop) const SizedBox(height: 12),
            if (isDesktop)
              CButton(
                onPressed: _toggleSendWindow,
                leading: const Icon(Icons.send),
                label: '打开发送文件窗口',
              ),
          ],
        ),
      ),
    );
  }

  /// 切换历史记录多窗口的显示/隐藏
  Future<void> _toggleHistoryWindow() async {
    final popupWindows = ref.read(popupWindowsProvider.notifier);
    await popupWindows.toggle(.history);
  }

  /// 切换文件发送多窗口的显示/隐藏
  Future<void> _toggleSendWindow() async {
    final popupWindows = ref.read(popupWindowsProvider.notifier);
    await popupWindows.toggle(.send);
  }

  /// 弹出最简提示弹窗：正文与底部按钮均为空，只保留通用弹窗过渡与提示面板。
  Future<void> _openTips(BuildContext context) async {
    await dialogManager.tips(context, text: '最简提示弹窗');
  }

  /// 直接执行 SQL 删除设备表全部数据
  /// 仅用于开发阶段快速调整数据，不走配对/清理业务逻辑。
  Future<void> _clearAllDevices() async {
    await ref.deviceDao.removeAll();
    // 直接删表绕过了 DeviceNotifier 的内存态，重建 provider 重新从表加载。
    ref.invalidate(deviceProvider);
  }

  /// 直接向数据库写入指定数量内容不同的文本历史与操作记录，不推送同步，
  /// 供对端触发补数请求时拉取。
  Future<void> _triggerRecords() async {
    final localInfo = await ref.read(localDeviceInfoProvider.future);
    await ref.read(historyRecorderProvider.future);
    final idGenerator = ref.read(idProvider);
    final baseInfo = localInfo.baseDeviceInfo;
    final historyDao = ref.historyDao;
    final opRecordDao = ref.operationRecordDao;
    final recorder = ref.read(historyRecorderProvider.notifier);
    final now = DateTime.now();
    for (var i = 0; i < _triggerRecordCount; i++) {
      final content = '调试同步记录 ${now.millisecondsSinceEpoch}-${i + 1}';
      final history = History(
        id: idGenerator.nextId(),
        uid: 0,
        time: now.toString(),
        content: content,
        type: HistoryContentType.text.value,
        devId: baseInfo.guid,
        top: false,
        sync: false,
        size: content.length,
        extracted: null,
      );
      await historyDao.add(history);
      final opRecord = newOperationRecord(idGenerator, baseInfo, .history, .add, history.id.toString());
      await opRecordDao.add(opRecord);
      recorder.emitDelta(HistoryDeltaEvent(history: history, operation: .add));
    }
  }

  /// 向所有在线已配对设备发起补数请求，用于手动验证同步进度展示。
  Future<void> _requestMissingData() async {
    final deviceState = await ref.read(deviceProvider.future);
    final sessionNotifier = ref.read(sessionProvider.notifier);
    for (final device in deviceState.onlineAndPairedList) {
      await sessionNotifier.requestMissingData(device.guid);
    }
  }

  /// 构建弹窗底部按钮组示例。
  DialogActions _buildActions() {
    return const DialogActions(
      cancel: DialogAction(text: '取消'),
      confirm: DialogAction(text: '确定'),
    );
  }

  /// 弹出通用边框弹窗；正文由示例 widget 填充，演示外部内容接入。
  void _openFrame(
    BuildContext context, {
    double? width,
    double? height,
    bool dismissible = true,
    bool showCloseButton = true,
    Widget? footer,
    DialogActions? actions,
  }) {
    dialogManager.frame(
      context,
      icon: Icons.bug_report_outlined,
      title: '调试弹窗',
      width: width,
      height: height,
      dismissible: dismissible,
      showCloseButton: showCloseButton,
      footer: footer,
      actions: actions,
      content: const _DebugFrameContent(),
    );
  }
}

/// 弹窗正文示例：非滚动内容，由边框统一包裹滚动以演示 header/footer 固定。
class _DebugFrameContent extends StatelessWidget {
  const _DebugFrameContent();

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (var i = 0; i < 30; i++)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Text('外部内容项 $i'),
          ),
      ],
    );
  }
}
