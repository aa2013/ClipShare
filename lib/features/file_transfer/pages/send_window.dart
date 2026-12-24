import 'package:clipshare/core/constants/platform_constants.dart';
import 'package:clipshare/core/platform/desktop/window/popup_window/popup_windows_provider.dart';
import 'package:clipshare/features/file_transfer/providers/send_compose_provider.dart';
import 'package:clipshare/features/file_transfer/utils/pending_file_picker.dart';
import 'package:clipshare/features/file_transfer/utils/pending_file_resolver.dart';
import 'package:clipshare/features/file_transfer/widgets/pending_file_list.dart';
import 'package:clipshare/features/file_transfer/widgets/send_compose_widgets.dart';
import 'package:clipshare/l10n/l10n.dart';
import 'package:clipshare/shared/enums/popup_window/popup_kind.dart';
import 'package:clipshare/shared/extensions/context_extension.dart';
import 'package:clipshare/shared/utils/log.dart';
import 'package:clipshare/shared/utils/toast.dart';
import 'package:clipshare/shared/widgets/drop_veil.dart';
import 'package:clipshare/shared/widgets/external_drop_region.dart';
import 'package:clipshare_ui/clipshare_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// 提交成功后延迟隐藏弹窗的时长。
const Duration _hideDelay = Duration(seconds: 2);

/// toast 退场动画等待时长；窗口隐藏前先让提示收起，避免下次打开闪回。
const Duration _toastExitDelay = Duration(milliseconds: 200);

/// 桌面文件发送弹窗：接收设备多选 + 待发文件清单 + 本地选择与提交。
///
/// 窗口由 [PopupWindows] 创建并常驻，待发文件与选中设备复用全局 [SendComposeNotifier]，
/// 与主窗口的发送遮罩共享同一份草稿；隐藏/关闭时清空待发文件，每次重新显示时按默认规则重置设备选中。
class SendWindow extends ConsumerStatefulWidget {
  const SendWindow({super.key});

  @override
  ConsumerState<SendWindow> createState() => _SendWindowState();
}

class _SendWindowState extends ConsumerState<SendWindow> {
  static const tag = 'SendWindow';

  /// 是否有文件正悬停在窗口上，决定拖入提示层。
  var _dragActive = false;

  /// 提交进行中，防止连点重复入队。
  var _submitting = false;

  @override
  void initState() {
    super.initState();
    // 窗口首次创建时按默认规则选中设备；重新显示时的重置见 build 内的 visible 监听。
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) {
        return;
      }
      _applyDefaultSelection();
    });
  }

  /// 弹窗打开时的默认选中：默认不选，仅唯一在线设备时自动选中第一个。
  void _applyDefaultSelection() {
    final composeNotifier = ref.read(sendComposeProvider.notifier);
    composeNotifier.resetToDefaultSelection();
  }

  @override
  Widget build(BuildContext context) {
    final sp = context.cSpacings;
    final compose = ref.watch(sendComposeProvider);
    final composeNotifier = ref.read(sendComposeProvider.notifier);
    // 窗口隐藏/关闭时清空待发文件；重新显示时重新应用默认选中，隐藏期间的选中不延续到下一次打开。
    ref.listen(
      popupWindowsProvider.select((slots) => slots[PopupKind.send]?.visible ?? false),
      (previous, next) {
        if (previous == true && !next) {
          composeNotifier.clearFiles();
          return;
        }
        if (next && previous == false) {
          _applyDefaultSelection();
        }
      },
    );
    final canSubmit = compose.files.isNotEmpty && compose.selectedDevIds.isNotEmpty && !_submitting;
    final content = Material(
      type: MaterialType.transparency,
      child: Stack(
        children: [
          Positioned.fill(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: EdgeInsets.fromLTRB(sp.sp4, sp.sp3, sp.sp4, sp.sp1),
                  child: SendSectionHead(text: l10n.sendTo),
                ),
                Padding(
                  padding: EdgeInsets.symmetric(horizontal: sp.sp4),
                  child: const SendDeviceChips(),
                ),
                Padding(
                  padding: EdgeInsets.fromLTRB(sp.sp4, sp.sp3, sp.sp4, sp.sp1),
                  child: PendingFilesHeader(
                    fileCount: compose.files.length,
                    onClear: composeNotifier.clearFiles,
                  ),
                ),
                Expanded(
                  child: Padding(
                    padding: EdgeInsets.symmetric(horizontal: sp.sp4),
                    child: PendingFileList(
                      files: compose.files,
                      onRemove: composeNotifier.removeFile,
                      dragSupported: isDesktop,
                    ),
                  ),
                ),
                Padding(
                  padding: EdgeInsets.fromLTRB(sp.sp4, sp.sp2, sp.sp4, sp.sp2),
                  child: SendComposeActions(
                    canSubmit: canSubmit,
                    onChoose: _pickFiles,
                    onSubmit: _submit,
                  ),
                ),
              ],
            ),
          ),
          if (_dragActive) const Positioned.fill(child: DropVeil()),
        ],
      ),
    );
    // 系统拖放目标按窗口注册：多窗口应用必须显式传入当前弹窗的原生窗口，
    // 交给组件按焦点自行挑选时可能落到别的窗口，弹窗内收不到系统拖放。
    final window = ref.watch(popupWindowsProvider.select((slots) => slots[PopupKind.send]?.window));
    if (window == null) {
      return content;
    }
    return ExternalDropRegion(
      window: window,
      onDragActiveChanged: _setDragActive,
      onDropped: _handleDrop,
      child: content,
    );
  }

  /// 切换拖入提示层；状态未变化时不重建。
  void _setDragActive(bool active) {
    if (_dragActive == active) {
      return;
    }
    setState(() => _dragActive = active);
  }

  /// 处理系统拖入的文件路径：解析为待发条目后入列。
  Future<void> _handleDrop(List<String> filePaths) async {
    _setDragActive(false);
    if (filePaths.isEmpty) {
      return;
    }
    final result = await resolvePendingFilesFromPaths(filePaths);
    if (!mounted) {
      return;
    }
    if (result.files.isEmpty) {
      return;
    }
    final composeNotifier = ref.read(sendComposeProvider.notifier);
    composeNotifier.addFiles(result.files);
  }

  /// 打开系统文件选择器并加入待发清单。
  Future<void> _pickFiles() async {
    final result = await pickPendingFilesFromSystem();
    if (!mounted || result == null) {
      return;
    }
    if (result.failedCount > 0) {
      _showToast(l10n.failedToLoad, CToastType.warn);
    }
    if (result.files.isEmpty) {
      return;
    }
    final composeNotifier = ref.read(sendComposeProvider.notifier);
    composeNotifier.addFiles(result.files);
  }

  /// 提交待发文件到选中设备；成功后提示并延迟隐藏弹窗，设备选中保留。
  Future<void> _submit() async {
    final compose = ref.read(sendComposeProvider);
    if (_submitting || compose.files.isEmpty || compose.selectedDevIds.isEmpty) {
      return;
    }
    final windowId = context.popupWindowId;
    setState(() => _submitting = true);
    final composeNotifier = ref.read(sendComposeProvider.notifier);
    bool sent;
    try {
      sent = await composeNotifier.submit();
    } catch (err, stack) {
      // 目录无权限或文件已删除时展开/提交可能抛异常，记录日志并恢复按钮可用
      logger.error(tag, err, stack);
      if (!mounted) {
        return;
      }
      setState(() => _submitting = false);
      _showToast(l10n.failed, CToastType.err);
      return;
    }
    if (!mounted) {
      return;
    }
    setState(() => _submitting = false);
    if (!sent) {
      _showToast(l10n.pleaseSelectDevices, CToastType.warn);
      return;
    }
    composeNotifier.clearFiles();
    _showToast(l10n.startSendFileToast, CToastType.ok);
    // 延迟关闭留出成功提示与清空反馈的展示时间；窗口隐藏后页面状态保留。
    await Future.delayed(_hideDelay);
    if (!mounted || windowId == null) {
      return;
    }
    // 隐藏后 TickerMode 暂停 toast 计时，先收起提示并等退场动画播完再隐藏。
    _dismissToasts();
    await Future.delayed(_toastExitDelay);
    if (!mounted) {
      return;
    }
    final popupWindows = ref.read(popupWindowsProvider.notifier);
    popupWindows.hideByWindowId(windowId);
  }

  /// 在弹窗内展示 toast；控制器由窗口外壳提供。
  void _showToast(String text, CToastType type) {
    toastControllerOf(context).show(text, type: type);
  }

  /// 收起窗口内尚未消失的 toast。
  void _dismissToasts() {
    final controller = toastControllerOf(context);
    for (final item in controller.items) {
      controller.dismiss(item.id);
    }
  }
}
