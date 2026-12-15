import 'dart:math';

import 'package:clipshare/core/database/tables/device.dart';
import 'package:clipshare/core/platform/desktop/window/popup_window/popup_windows_provider.dart';
import 'package:clipshare/core/services/device/device_provider.dart';
import 'package:clipshare/core/services/transport/file/models/pending_transfer_file.dart';
import 'package:clipshare/features/device/widgets/device_platform_icon.dart';
import 'package:clipshare/features/file_transfer/providers/send_compose_provider.dart';
import 'package:clipshare/features/file_transfer/utils/pending_file_picker.dart';
import 'package:clipshare/features/file_transfer/utils/pending_file_resolver.dart';
import 'package:clipshare/l10n/l10n.dart';
import 'package:clipshare/shared/enums/popup_window/popup_kind.dart';
import 'package:clipshare/shared/extensions/context_extension.dart';
import 'package:clipshare/shared/extensions/number_extension.dart';
import 'package:clipshare/shared/extensions/platform_extension.dart';
import 'package:clipshare/shared/utils/dialog.dart';
import 'package:clipshare/shared/utils/log.dart';
import 'package:clipshare/shared/widgets/drop_veil.dart';
import 'package:clipshare_ui/clipshare_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nativeapi_flutter/nativeapi_flutter.dart';

/// 平铺设备 chip 上限；超出的设备收进「更多」选择弹窗。
const int _chipLimit = 3;

/// chip 内设备名单行最大宽度，避免长名称把 chip 撑出窗口。
const double _chipLabelMaxWidth = 150;

/// 「更多」chip 上溢选提示点的边长。
const double _overflowDotSize = 6;

/// 待发文件行高。
const double _fileRowHeight = 36;

/// 待发文件图标容器边长。
const double _fileIconBoxSize = 28;

/// 设备选择弹窗中的平台图标尺寸。
const double _pickerDeviceIconSize = 28;

/// 提交成功后延迟隐藏弹窗的时长。
const Duration _hideDelay = Duration(seconds: 2);

/// toast 退场动画等待时长；窗口隐藏前先让提示收起，避免下次打开闪回。
const Duration _toastExitDelay = Duration(milliseconds: 200);

/// 桌面文件发送弹窗：接收设备多选 + 待发文件清单 + 本地选择与提交。
///
/// 窗口由 [PopupWindows] 创建并常驻，待发文件与选中设备复用全局 [SendComposeNotifier]，
/// 与主窗口的发送遮罩共享同一份草稿；每次重新显示时按默认规则重置设备选中。
class SendWindow extends ConsumerStatefulWidget {
  const SendWindow({super.key});

  @override
  ConsumerState<SendWindow> createState() => _SendWindowState();
}

class _SendWindowState extends ConsumerState<SendWindow> {
  static const tag = 'SendWindow';

  /// 窗口内反馈用 toast；弹窗不在主窗口的 toast 宿主内，需自备宿主。
  final _toastController = CToastController();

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

  @override
  void dispose() {
    _toastController.dispose();
    super.dispose();
  }

  /// 弹窗打开时的默认选中：默认不选，仅唯一在线设备时自动选中第一个。
  void _applyDefaultSelection() {
    final composeNotifier = ref.read(sendComposeProvider.notifier);
    composeNotifier.resetToDefaultSelection();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final sp = context.cSpacings;
    final compose = ref.watch(sendComposeProvider);
    final composeNotifier = ref.read(sendComposeProvider.notifier);
    final devices = ref.watch(deviceProvider).value?.onlineAndPairedList ?? const <Device>[];
    // 窗口隐藏后再显示时重新应用默认选中，隐藏期间的选中不延续到下一次打开。
    ref.listen(
      popupWindowsProvider.select((slots) => slots[PopupKind.send]?.visible ?? false),
      (previous, next) {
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
                  padding: EdgeInsets.fromLTRB(sp.sp4, sp.sp3, sp.sp4, 0),
                  child: Text(
                    l10n.sendFiles,
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: colors.ink,
                    ),
                  ),
                ),
                Padding(
                  padding: EdgeInsets.fromLTRB(sp.sp4, sp.sp3, sp.sp4, sp.sp1),
                  child: _buildSectionHead(context, l10n.sendTo),
                ),
                Padding(
                  padding: EdgeInsets.symmetric(horizontal: sp.sp4),
                  child: _buildDeviceChips(context, devices, compose),
                ),
                Padding(
                  padding: EdgeInsets.fromLTRB(sp.sp4, sp.sp3, sp.sp4, sp.sp1),
                  child: Row(
                    children: [
                      Expanded(
                        child: _buildSectionHead(
                          context,
                          l10n.sendPendingCount('${compose.files.length}'),
                        ),
                      ),
                      CIconButton(
                        size: .sm,
                        tooltip: l10n.clearPendingFiles,
                        onPressed: () => composeNotifier.clearFiles(),
                        icon: const Icon(Icons.clear_all_outlined),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: Padding(
                    padding: EdgeInsets.symmetric(horizontal: sp.sp4),
                    child: compose.files.isEmpty
                        ? _buildEmpty(context)
                        : _buildFileList(context, compose.files),
                  ),
                ),
                Padding(
                  padding: EdgeInsets.fromLTRB(sp.sp4, sp.sp2, sp.sp4, sp.sp2),
                  child: _buildActions(context, canSubmit),
                ),
              ],
            ),
          ),
          if (_dragActive) const Positioned.fill(child: DropVeil()),
          Positioned.fill(child: CToastHost(controller: _toastController)),
        ],
      ),
    );
    // 系统拖放目标按窗口注册：多窗口应用必须显式传入当前弹窗的原生窗口，
    // 交给组件按焦点自行挑选时可能落到别的窗口，弹窗内收不到系统拖放。
    final window = ref.watch(popupWindowsProvider.select((slots) => slots[PopupKind.send]?.window));
    if (window == null) {
      return content;
    }
    return DropRegion(
      window: window,
      onDragEntered: (_) => _setDragActive(true),
      onDragExited: () => _setDragActive(false),
      onDropped: (details) => _handleDrop(details.filePaths),
      child: content,
    );
  }

  /// 区头文案。
  Widget _buildSectionHead(BuildContext context, String text) {
    return Text(
      text,
      style: TextStyle(
        fontSize: 13,
        fontWeight: FontWeight.w600,
        color: context.appColors.ink,
      ),
    );
  }

  /// 接收设备区：平铺前几个 chip，其余走「更多」设备选择弹窗。
  Widget _buildDeviceChips(BuildContext context, List<Device> devices, SendComposeState compose) {
    final colors = context.appColors;
    final sp = context.cSpacings;
    if (devices.isEmpty) {
      return Text(
        l10n.noOnlineDevices,
        style: TextStyle(fontSize: 12, color: colors.faint),
      );
    }
    final composeNotifier = ref.read(sendComposeProvider.notifier);
    final selectedDevIds = compose.selectedDevIds;
    final visible = devices.take(_chipLimit).toList(growable: false);
    final overflowSelected = devices.skip(_chipLimit).any((dev) => selectedDevIds.contains(dev.guid));
    return Wrap(
      spacing: sp.sp2,
      runSpacing: sp.sp2,
      children: [
        for (final dev in visible)
          CChip(
            selected: selectedDevIds.contains(dev.guid),
            leading: Icon(resolveDeviceIcon(PlatformType(dev.type))),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: _chipLabelMaxWidth),
              child: Text(
                dev.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            onTap: () => composeNotifier.toggleDevice(dev.guid),
          ),
        if (devices.length > _chipLimit)
          CChip(
            selected: overflowSelected,
            leading: const Icon(Icons.add),
            label: l10n.more,
            trailing: overflowSelected ? _buildOverflowDot(context) : null,
            onTap: _openDevicePicker,
          ),
      ],
    );
  }

  /// 「更多」chip 的溢选提示点。
  Widget _buildOverflowDot(BuildContext context) {
    return Container(
      width: _overflowDotSize,
      height: _overflowDotSize,
      decoration: BoxDecoration(
        color: context.appColors.brand,
        shape: BoxShape.circle,
      ),
    );
  }

  /// 待发文件清单；唯一弹性滚动区。
  Widget _buildFileList(BuildContext context, List<PendingTransferFile> files) {
    final colors = context.appColors;
    final sp = context.cSpacings;
    final radii = context.cRadii;
    final composeNotifier = ref.read(sendComposeProvider.notifier);
    return ListView.builder(
      padding: EdgeInsets.only(bottom: sp.sp2),
      itemCount: files.length,
      itemBuilder: (context, index) {
        final file = files[index];
        return SizedBox(
          height: _fileRowHeight,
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
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                        height: 1.2,
                        color: colors.ink,
                      ),
                    ),
                    Text(
                      file.isDirectory ? l10n.folder : file.size.sizeStr,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 10,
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
                onPressed: () => composeNotifier.removeFile(file),
                icon: const Icon(Icons.close),
              ),
            ],
          ),
        );
      },
    );
  }

  /// 空文件态：提示拖入或从本地选择文件。
  Widget _buildEmpty(BuildContext context) {
    final colors = context.appColors;
    final sp = context.cSpacings;
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.upload_file, size: 24, color: colors.faint),
          SizedBox(height: sp.sp2),
          Text(
            l10n.dragFileToSend,
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 12, color: colors.faint),
          ),
        ],
      ),
    );
  }

  /// 动作条：左侧本地选择，右侧提交；无文件或未选设备时提交禁用。
  /// 两个按钮按可用宽度均分，长翻译下按钮内文字省略，不撑出窗口。
  Widget _buildActions(BuildContext context, bool canSubmit) {
    final sp = context.cSpacings;
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Flexible(
          child: CButton(
            size: .sm,
            tone: .plain,
            leading: const Icon(Icons.folder_open),
            onPressed: _pickFiles,
            child: Flexible(
              child: Text(
                l10n.chooseFromLocal,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ),
        ),
        SizedBox(width: sp.sp2),
        Flexible(
          child: CButton(
            size: .sm,
            leading: Transform.rotate(
              angle: -45 * (pi / 180),
              child: const Icon(Icons.send),
            ),
            onPressed: canSubmit ? _submit : null,
            child: Flexible(
              child: Text(
                l10n.joinSendQueue,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ),
        ),
      ],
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

  /// 「更多」设备选择弹窗：复用通用选择器，确认后整体替换选中集合。
  Future<void> _openDevicePicker() async {
    final deviceState = ref.read(deviceProvider).value;
    final devices = deviceState?.onlineAndPairedList ?? const <Device>[];
    final selectedDevIds = ref.read(sendComposeProvider).selectedDevIds;
    final composeNotifier = ref.read(sendComposeProvider.notifier);
    List<String>? picked;
    late final DialogController dialog;
    dialog = dialogManager.open(
      context,
      CPickerDialog(
        open: true,
        title: l10n.pickDevices,
        groups: [
          CPickerGroup(
            key: 'devices',
            title: l10n.onlineDevices,
            options: [
              for (final dev in devices)
                CPickerOption(
                  key: dev.guid,
                  label: dev.name,
                  sub: _protocolLabelOf(deviceState, dev),
                  icon: DevicePlatformIcon(
                    platform: PlatformType(dev.type),
                    isConnected: true,
                    size: _pickerDeviceIconSize,
                  ),
                ),
            ],
          ),
        ],
        selected: selectedDevIds.toList(growable: false),
        searchHint: l10n.search,
        emptyText: l10n.noMatch,
        cancelText: l10n.dialogCancelText,
        confirmText: l10n.confirm,
        onCommit: (keys) {
          picked = keys;
          return true;
        },
        onClose: () => dialog.close(),
      ),
      // 遮罩与模糊由选择器自身绘制，透明路由遮罩避免叠加变暗。
      barrierColor: Colors.transparent,
    );
    await dialog.future;
    if (!mounted || picked == null) {
      return;
    }
    composeNotifier.setSelectedDevices(picked!);
  }

  /// 某设备当前传输协议的展示文案；协议未知时返回 null。
  String? _protocolLabelOf(DeviceState? deviceState, Device dev) {
    final protocol = deviceState?.registry.getProtocol(dev.guid);
    if (protocol == null) {
      return null;
    }
    return protocol.label;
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

  /// 在弹窗内展示 toast。
  void _showToast(String text, CToastType type) {
    _toastController.show(text, type: type);
  }

  /// 收起窗口内尚未消失的 toast。
  void _dismissToasts() {
    for (final item in _toastController.items) {
      _toastController.dismiss(item.id);
    }
  }
}
