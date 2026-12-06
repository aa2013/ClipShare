import 'dart:async';

import 'package:clipshare/core/database/tables/device.dart';
import 'package:clipshare/core/services/device/device_provider.dart';
import 'package:clipshare/core/services/transport/socket/session/reconnect_provider.dart';
import 'package:clipshare/core/services/transport/socket/session/session_provider.dart';
import 'package:clipshare/features/device/utils/device_protocol_label.dart';
import 'package:clipshare/features/device/widgets/device_platform_icon.dart';
import 'package:clipshare/features/history/widgets/copy_icon_button.dart';
import 'package:clipshare/features/home/providers/drawer_provider.dart';
import 'package:clipshare/l10n/l10n.dart';
import 'package:clipshare/shared/enums/transport_protocol.dart';
import 'package:clipshare/shared/extensions/context_extension.dart';
import 'package:clipshare/shared/extensions/number_extension.dart';
import 'package:clipshare/shared/extensions/platform_extension.dart';
import 'package:clipshare/shared/widgets/base/empty_content.dart';
import 'package:clipshare_clipboard_listener/clipboard_manager.dart';
import 'package:clipshare_clipboard_listener/enums.dart';
import 'package:clipshare_ui/clipshare_ui.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// 设备详情抽屉：信息展示与重命名/连接切换/同步/取消配对动作。
class DeviceDetailDrawer extends ConsumerWidget {
  /// 抽屉展示的设备 id；按 id 实时读取设备状态，避免抽屉内快照过期。
  final String deviceGuid;

  final ValueChanged<Device> onRename;
  final ValueChanged<Device> onToggleConnection;
  final ValueChanged<Device> onSync;
  final ValueChanged<Device> onUnpair;

  const DeviceDetailDrawer({
    super.key,
    required this.deviceGuid,
    required this.onRename,
    required this.onToggleConnection,
    required this.onSync,
    required this.onUnpair,
  });

  /// 关闭当前抽屉。
  void _closeDrawer(WidgetRef ref) {
    unawaited(ref.read(drawerProvider).controller.popWithAnimation());
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final deviceState = ref.watch(deviceProvider).requireValue;
    final device = deviceState.getStoredById(deviceGuid);
    if (device == null || !device.isPaired) {
      return CDrawerPanel(
        title: l10n.deviceDetailTitle,
        closeTooltip: l10n.close,
        onClose: () => _closeDrawer(ref),
        child: const Center(child: EmptyContent(size: 80)),
      );
    }
    final protocol = deviceState.registry.getProtocol(deviceGuid);
    final connected = protocol != null;
    final resolvedProtocol = protocol ?? TransportProtocol.direct;
    final reconnecting = ref.watch(reconnectProvider).contains(deviceGuid);
    final connecting = ref.watch(deviceConnectingProvider).contains(deviceGuid);
    final pending = reconnecting || connecting;
    final protocolLabel = connected ? deviceProtocolLabel(resolvedProtocol) : l10n.disconnected;
    final toggleTooltip = pending
        ? (reconnecting ? l10n.devicePageReconnecting : l10n.connecting)
        : (connected ? l10n.devicePageDisconnect : l10n.devicePageReconnect);
    return CDrawerPanel(
      title: l10n.deviceDetailTitle,
      closeTooltip: l10n.close,
      onClose: () => _closeDrawer(ref),
      footer: Row(
        mainAxisAlignment: MainAxisAlignment.start,
        children: [
          _buildAction(
            tooltip: l10n.rename,
            icon: const Icon(Icons.edit_outlined),
            onPressed: () => onRename(device),
          ),
          _buildAction(
            tooltip: toggleTooltip,
            icon: pending
                ? const _RotatingSyncIcon()
                : Icon(connected ? Icons.link_off : Icons.link),
            onPressed: pending ? null : () => onToggleConnection(device),
          ),
          if (connected)
            _buildAction(
              tooltip: l10n.syncData,
              icon: const Icon(Icons.sync),
              onPressed: () => onSync(device),
            ),
          _buildAction(
            tooltip: l10n.devicePageUnpairedButtonText,
            icon: const Icon(Icons.block),
            onPressed: () => onUnpair(device),
            danger: true,
          ),
        ],
      ),
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildHead(context, device, connected, protocolLabel),
            SizedBox(height: context.cSpacings.sp5),
            _buildInfoRows(context, device, connected, protocolLabel),
          ],
        ),
      ),
    );
  }

  /// 平台图标 + 名称 + 平台与协议副行。
  Widget _buildHead(BuildContext context, Device device, bool connected, String protocolLabel) {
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
              Text(
                device.displayName,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: offline ? colors.muted : colors.ink,
                ),
              ),
              SizedBox(height: sp.sp1 / 2),
              Text(
                '${device.type} · $protocolLabel',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 12,
                  color: colors.muted,
                ),
              ),
            ],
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
        CopyIconButton(
          onClick: () {
            clipboardManager.copy(ClipboardContentType.text, value);
          },
        ),
      ],
    );
  }

  /// 底栏图标动作；[onPressed] 为空时禁用。
  Widget _buildAction({
    required String tooltip,
    required Widget icon,
    required VoidCallback? onPressed,
    bool danger = false,
  }) {
    return CIconButton(
      icon: icon,
      tooltip: tooltip,
      onPressed: onPressed,
      size: .md,
      tone: danger ? CButtonTone.danger : CButtonTone.plain,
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
      child: const Icon(Icons.sync),
    );
  }
}
