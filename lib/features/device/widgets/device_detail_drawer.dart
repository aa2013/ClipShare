import 'dart:async';

import 'package:clipshare/core/database/tables/device.dart';
import 'package:clipshare/core/services/device/device_provider.dart';
import 'package:clipshare/core/services/transport/socket/session/reconnect_provider.dart';
import 'package:clipshare/core/services/transport/socket/session/session_provider.dart';
import 'package:clipshare/features/device/utils/device_protocol_label.dart';
import 'package:clipshare/features/device/widgets/device_connection_badge.dart';
import 'package:clipshare/features/device/widgets/device_platform_icon.dart';
import 'package:clipshare/features/history/widgets/copy_icon_button.dart';
import 'package:clipshare/features/home/providers/drawer_provider.dart';
import 'package:clipshare/l10n/l10n.dart';
import 'package:clipshare/shared/enums/transport_protocol.dart';
import 'package:clipshare/shared/extensions/context_extension.dart';
import 'package:clipshare/shared/extensions/number_extension.dart';
import 'package:clipshare/shared/extensions/platform_extension.dart';
import 'package:clipshare/shared/models/dialog_actions.dart';
import 'package:clipshare/shared/utils/dialog.dart';
import 'package:clipshare/shared/utils/toast.dart';
import 'package:clipshare/shared/widgets/base/empty_content.dart';
import 'package:clipshare_clipboard_listener/clipboard_manager.dart';
import 'package:clipshare_clipboard_listener/enums.dart';
import 'package:clipshare_ui/clipshare_ui.dart';
import 'package:drift/drift.dart' show Value;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// 设备详情抽屉：信息展示与重命名/连接切换/同步/取消配对动作。
class DeviceDetailDrawer extends ConsumerStatefulWidget {
  /// 抽屉展示的设备 id；按 id 实时读取设备状态，避免抽屉内快照过期。
  final String deviceGuid;

  /// 打开抽屉时是否直接进入名称编辑态。
  final bool startEditingName;

  final ValueChanged<Device> onToggleConnection;
  final ValueChanged<Device> onSync;
  final ValueChanged<Device> onUnpair;

  const DeviceDetailDrawer({
    super.key,
    required this.deviceGuid,
    this.startEditingName = false,
    required this.onToggleConnection,
    required this.onSync,
    required this.onUnpair,
  });

  @override
  ConsumerState<DeviceDetailDrawer> createState() => _DeviceDetailDrawerState();
}

class _DeviceDetailDrawerState extends ConsumerState<DeviceDetailDrawer> {
  /// 抽屉滑入动画结束后再补一次聚焦，避免输入框初始焦点被右键菜单浮层抢走。
  static const _focusRetryDelay = Duration(milliseconds: 300);

  late final TextEditingController _nameController;
  late final FocusNode _nameFocusNode;

  /// 名称是否处于内联编辑态。
  var _editing = false;

  /// 主动退出编辑（保存/取消/关闭抽屉）时屏蔽失焦确认。
  var _suppressBlur = true;

  Device? get _currentDevice => ref.read(deviceProvider).value?.getStoredById(widget.deviceGuid);

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController();
    _nameFocusNode = FocusNode()..addListener(_onNameFocusChanged);
    _editing = widget.startEditingName;
    final device = ref.read(deviceProvider).value?.getStoredById(widget.deviceGuid);
    if (device != null) {
      _nameController.text = device.name;
    }
    if (_editing) {
      _suppressBlur = false;
      _scheduleNameFocus();
    }
  }

  @override
  void dispose() {
    _nameFocusNode.removeListener(_onNameFocusChanged);
    _nameFocusNode.dispose();
    _nameController.dispose();
    super.dispose();
  }

  /// 关闭当前抽屉；编辑中关闭视为放弃修改。
  void _closeDrawer() {
    _suppressBlur = true;
    unawaited(ref.read(drawerProvider).controller.popWithAnimation());
  }

  /// 名称输入失焦时询问是否保存。
  void _onNameFocusChanged() {
    if (_nameFocusNode.hasFocus) {
      return;
    }
    if (!_editing || _suppressBlur) {
      return;
    }
    _suppressBlur = true;
    unawaited(_handleNameBlur());
  }

  /// 失焦确认：确定保存并退出，取消放弃修改并退出。
  Future<void> _handleNameBlur() async {
    final device = _currentDevice;
    if (device == null) {
      if (mounted) {
        setState(() => _editing = false);
      }
      return;
    }
    final confirmed = await _confirmSaveName();
    if (!mounted) {
      return;
    }
    if (!confirmed) {
      setState(() => _editing = false);
      return;
    }
    final saved = await _saveName(device);
    if (!mounted) {
      return;
    }
    if (saved) {
      setState(() => _editing = false);
    } else {
      _suppressBlur = false;
      _nameFocusNode.requestFocus();
    }
  }

  /// 是否保存名称修改的确认弹窗。
  Future<bool> _confirmSaveName() async {
    var confirmed = false;
    final dialog = await dialogManager.tips(
      context,
      text: l10n.confirmRenameText,
      actions: DialogActions(
        cancel: const DialogAction(),
        confirm: DialogAction(onPressed: () => confirmed = true),
      ),
    );
    await dialog?.future;
    return confirmed;
  }

  /// 进入名称编辑态，输入框自动聚焦。
  void _startEditing(Device device) {
    _nameController.text = device.name;
    _suppressBlur = false;
    setState(() => _editing = true);
    _scheduleNameFocus();
  }

  /// 首帧后聚焦；右键菜单浮层可能稍后抢焦点，再延迟补一次。
  void _scheduleNameFocus() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _editing && !_suppressBlur) {
        _nameFocusNode.requestFocus();
      }
    });
    unawaited(Future<void>.delayed(_focusRetryDelay, () {
      if (mounted && _editing && !_suppressBlur && !_nameFocusNode.hasFocus) {
        _nameFocusNode.requestFocus();
      }
    }));
  }

  /// 放弃修改并退出编辑态。
  void _cancelEditing() {
    _suppressBlur = true;
    setState(() => _editing = false);
  }

  /// 提交名称修改；保存成功后退出编辑态。
  Future<void> _submitName(Device device) async {
    if (_suppressBlur) {
      return;
    }
    _suppressBlur = true;
    final saved = await _saveName(device);
    if (!mounted) {
      return;
    }
    if (saved) {
      setState(() => _editing = false);
    } else {
      _suppressBlur = false;
      _nameFocusNode.requestFocus();
    }
  }

  /// 写入设备自定义名称。
  Future<bool> _saveName(Device device) async {
    final name = _nameController.text.trim();
    final saved = await ref.read(deviceProvider.notifier).addOrUpdate(
      device.copyWith(customName: Value(name)),
    );
    if (!saved && mounted) {
      toast.error(context, l10n.saveFailed);
    }
    return saved;
  }

  @override
  Widget build(BuildContext context) {
    final deviceState = ref.watch(deviceProvider).requireValue;
    final device = deviceState.getStoredById(widget.deviceGuid);
    if (device == null || !device.isPaired) {
      return CDrawerPanel(
        title: l10n.deviceDetailTitle,
        closeTooltip: l10n.close,
        onClose: _closeDrawer,
        child: const Center(child: EmptyContent(size: 80)),
      );
    }
    final protocol = deviceState.registry.getProtocol(widget.deviceGuid);
    final connected = protocol != null;
    final resolvedProtocol = protocol ?? TransportProtocol.direct;
    final reconnecting = ref.watch(reconnectProvider).contains(widget.deviceGuid);
    final connecting = ref.watch(deviceConnectingProvider).contains(widget.deviceGuid);
    final pending = reconnecting || connecting;
    final pendingLabel = pending ? (reconnecting ? l10n.devicePageReconnecting : l10n.connecting) : null;
    final protocolLabel = connected ? deviceProtocolLabel(resolvedProtocol) : l10n.disconnected;
    final toggleTooltip = pending
        ? (reconnecting ? l10n.devicePageReconnecting : l10n.connecting)
        : (connected ? l10n.devicePageDisconnect : l10n.devicePageReconnect);
    return CDrawerPanel(
      title: l10n.deviceDetailTitle,
      closeTooltip: l10n.close,
      onClose: _closeDrawer,
      footer: Row(
        mainAxisAlignment: MainAxisAlignment.start,
        children: [
          _buildAction(
            tooltip: toggleTooltip,
            icon: pending
                ? const _RotatingSyncIcon()
                : Icon(connected ? Icons.link_off : Icons.link),
            onPressed: pending ? null : () => widget.onToggleConnection(device),
          ),
          if (connected)
            _buildAction(
              tooltip: l10n.syncData,
              icon: const Icon(Icons.sync_rounded),
              onPressed: () => widget.onSync(device),
            ),
          _buildAction(
            tooltip: l10n.devicePageUnpairedButtonText,
            icon: const Icon(Icons.block_flipped),
            onPressed: () => widget.onUnpair(device),
            danger: true,
          ),
        ],
      ),
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildHead(context, device, connected, protocolLabel, pendingLabel),
            SizedBox(height: context.cSpacings.sp5),
            _buildInfoRows(context, device, connected, protocolLabel),
          ],
        ),
      ),
    );
  }

  /// 平台图标 + 名称（可内联编辑） + 平台/协议与实时连接状态。
  Widget _buildHead(
    BuildContext context,
    Device device,
    bool connected,
    String protocolLabel,
    String? pendingLabel,
  ) {
    final colors = context.appColors;
    final sp = context.cSpacings;
    final offline = !connected;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        DevicePlatformIcon(
          platform: PlatformType(device.type),
          isConnected: connected,
          size: 44,
        ),
        SizedBox(width: sp.sp3),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _editing ? _buildNameEditor(context, device, offline) : _buildNameRow(context, device, offline),
              SizedBox(height: sp.sp1 / 2),
              Wrap(
                spacing: sp.sp1 + 2,
                runSpacing: 2,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(
                    '${device.type} · $protocolLabel',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12,
                      color: colors.muted,
                    ),
                  ),
                  if (pendingLabel != null)
                    DeviceConnectionBadge(
                      label: pendingLabel,
                      color: colors.muted,
                    ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }

  /// 展示态名称行：名称 + 重命名按钮。
  Widget _buildNameRow(BuildContext context, Device device, bool offline) {
    final colors = context.appColors;
    final sp = context.cSpacings;
    return Row(
      children: [
        Flexible(
          child: Text(
            device.displayName,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: offline ? colors.muted : colors.ink,
            ),
          ),
        ),
        SizedBox(width: sp.sp1),
        _buildAction(
          tooltip: l10n.rename,
          icon: const Icon(Icons.edit_note),
          onPressed: () => _startEditing(device),
          size: .sm,
        ),
      ],
    );
  }

  /// 编辑态名称行：输入框 + 确定/取消按钮。
  Widget _buildNameEditor(BuildContext context, Device device, bool offline) {
    final colors = context.appColors;
    final radii = context.cRadii;
    final sp = context.cSpacings;
    final outline = OutlineInputBorder(
      borderRadius: radii.borderMd,
      borderSide: BorderSide(color: colors.line2),
    );
    return Row(
      children: [
        Expanded(
          child: TextField(
            controller: _nameController,
            focusNode: _nameFocusNode,
            autofocus: true,
            textInputAction: TextInputAction.done,
            onSubmitted: (_) => unawaited(_submitName(device)),
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: offline ? colors.muted : colors.ink,
            ),
            decoration: InputDecoration(
              isDense: true,
              contentPadding: EdgeInsets.symmetric(horizontal: sp.sp2, vertical: sp.sp1 + 2),
              border: outline,
              enabledBorder: outline,
              focusedBorder: outline.copyWith(
                borderSide: BorderSide(color: colors.brand, width: 1.5),
              ),
            ),
          ),
        ),
        SizedBox(width: sp.sp1),
        // 点击按钮不回传失焦，避免先弹保存确认。
        TextFieldTapRegion(
          child: _buildAction(
            tooltip: l10n.save,
            icon: const Icon(Icons.check),
            onPressed: () => unawaited(_submitName(device)),
            size: .sm,
          ),
        ),
        TextFieldTapRegion(
          child: _buildAction(
            tooltip: l10n.dialogCancelText,
            icon: const Icon(Icons.close),
            onPressed: _cancelEditing,
            size: .sm,
          ),
        ),
      ],
    );
  }

  /// 状态 / 协议 / 设备 ID / 地址 / IP 信息行。
  Widget _buildInfoRows(
    BuildContext context,
    Device device,
    bool connected,
    String protocolLabel,
  ) {
    final theme = context.currentTheme;
    final colors = context.appColors;
    return Column(
      children: [
        _buildInfoRow(
          context,
          label: l10n.deviceStatusLabel,
          value: Text(
            connected ? l10n.online : l10n.offline,
            style: theme.textTheme.bodySmall?.copyWith(
              color: connected ? colors.ink : colors.muted,
            ),
          ),
        ),
        _buildInfoRow(
          context,
          label: l10n.deviceProtocolLabel,
          value: Text(
            protocolLabel,
            style: theme.textTheme.bodySmall?.copyWith(color: colors.ink),
          ),
        ),
        _buildInfoRow(
          context,
          label: l10n.deviceId,
          value: _buildCopyableValue(context, device.guid),
        ),
        _buildInfoRow(
          context,
          label: l10n.deviceCurrentAddressLabel,
          value: _buildCopyableValue(context, device.address),
        ),
        _buildInfoRow(
          context,
          label: l10n.deviceInternalAddressLabel,
          value: _buildCopyableValue(context, device.internalAddress),
        ),
      ],
    );
  }

  /// 详情行：左侧标签、右侧值。
  Widget _buildInfoRow(BuildContext context, {required String label, required Widget value}) {
    final theme = context.currentTheme;
    final colors = context.appColors;
    final sp = context.cSpacings;
    return Padding(
      padding: EdgeInsets.symmetric(vertical: sp.sp2),
      child: Row(
        children: [
          Text(
            label,
            style: theme.textTheme.bodySmall?.copyWith(color: colors.muted),
          ),
          SizedBox(width: sp.sp3),
          Expanded(child: value),
        ],
      ),
    );
  }

  /// 可复制值：为空显示 —，非空展示文本与复制按钮。
  Widget _buildCopyableValue(BuildContext context, String? value) {
    final theme = context.currentTheme;
    final colors = context.appColors;
    final sp = context.cSpacings;
    if (value == null || value.isEmpty) {
      return Text(
        '—',
        textAlign: TextAlign.right,
        style: theme.textTheme.bodySmall?.copyWith(color: colors.faint),
      );
    }
    return Row(
      mainAxisAlignment: MainAxisAlignment.end,
      children: [
        Flexible(
          child: CTooltip(
            message: value,
            child: Text(
              value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.right,
              style: theme.textTheme.bodySmall?.copyWith(
                color: colors.ink,
                fontFamily: 'monospace',
              ),
            ),
          ),
        ),
        SizedBox(width: sp.sp1),
        CopyIconButton(
          onClick: () {
            clipboardManager.copy(ClipboardContentType.text, value);
          },
        ),
      ],
    );
  }

  /// 图标动作；[onPressed] 为空时禁用。
  Widget _buildAction({
    required String tooltip,
    required Widget icon,
    required VoidCallback? onPressed,
    bool danger = false,
    CIconButtonSize size = CIconButtonSize.md,
  }) {
    return CIconButton(
      icon: icon,
      tooltip: tooltip,
      onPressed: onPressed,
      size: size,
      tone: danger ? .danger : .plain,
    );
  }
}

/// 连接中/重连中的旋转同步图标，节奏与卡片内提示一致。
class _RotatingSyncIcon extends StatefulWidget {
  const _RotatingSyncIcon();

  @override
  State<_RotatingSyncIcon> createState() => _RotatingSyncIconState();
}

class _RotatingSyncIconState extends State<_RotatingSyncIcon> with SingleTickerProviderStateMixin {
  late final _controller = AnimationController(
    vsync: this,
    duration: 3.s,
  )..repeat();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return RotationTransition(
      turns: _controller,
      child: const Icon(Icons.sync_rounded),
    );
  }
}
