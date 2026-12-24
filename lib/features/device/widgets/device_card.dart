import 'package:clipshare/core/database/tables/device.dart';
import 'package:clipshare/core/services/device/device_provider.dart';
import 'package:clipshare/l10n/l10n.dart';
import 'package:clipshare/shared/enums/transport_protocol.dart';
import 'package:clipshare/shared/extensions/platform_extension.dart';
import 'package:clipshare/shared/models/app/version.dart';
import 'package:clipshare/shared/utils/dialog.dart';
import 'package:clipshare_ui/clipshare_ui.dart';
import 'package:material_ui/material_ui.dart';

import '../utils/device_protocol_label.dart';
import 'device_connection_badge.dart';
import 'device_platform_icon.dart';

/// 设备卡片两行信息区（名称行 / 平台名行，协议图标 / 协议文本）的最小高度。
///
/// 已配对卡与发现占位卡共用，保证两卡等高；两行分置区域上下两端，
/// 行间留白由它决定，避免内容挤成一团使卡片显得扁薄。
const deviceCardInfoMinHeight = 36.0;

/// 设备卡片：左侧平台图标、中间名称/平台名与状态、右侧协议连接信息。
class DeviceCard extends StatelessWidget {
  /// 卡片展示的设备，发现列表与已配对列表共用。
  final Device device;
  final void Function(Device device, bool connected)? onTap;
  final void Function(Device device, bool connected)? onLongPress;

  /// 右键按下回调；已配对卡片用于弹出操作菜单。
  final GestureTapDownCallback? onSecondaryTapDown;
  final bool isPaired;
  final bool isConnected;

  /// 是否正在重连；仅已配对卡片会在平台名右侧展示"重连中"。
  final bool isReconnecting;

  /// 是否正在建立连接；仅已配对卡片在非重连场景展示"连接中"。
  final bool isConnecting;
  final AppVersion? minVersion;
  final AppVersion? targetVersion;
  final AppVersion selfVersion;
  final AppVersion selfMinVersion;
  final TransportProtocol protocol;

  const DeviceCard({
    super.key,
    required this.device,
    this.onTap,
    this.onLongPress,
    this.onSecondaryTapDown,
    required this.isPaired,
    required this.isConnected,
    required this.minVersion,
    required this.targetVersion,
    required this.selfVersion,
    required this.selfMinVersion,
    required this.protocol,
    this.isReconnecting = false,
    this.isConnecting = false,
  });

  /// 远端设备版本区间是否与本机兼容；缺少任一端版本时视为兼容。
  bool get isVersionCompatible {
    return isDeviceVersionCompatible(
      targetVersion: targetVersion,
      targetMinVersion: minVersion,
      selfVersion: selfVersion,
      selfMinVersion: selfMinVersion,
    );
  }

  /// 本机版本低于双方下限时提示的下限版本。
  AppVersion get _effectiveMinVersion {
    final selfMin = selfMinVersion;
    final targetMin = minVersion!;
    return selfMin > targetMin ? selfMin : targetMin;
  }

  /// 仅已配对且在线时用绿色平台图标表达在线态。
  bool get showConnectedAccent => isPaired && isConnected;

  @override
  Widget build(BuildContext context) {
    final device = this.device;
    final connected = isConnected;
    return CCard(
      onTap: onTap == null ? null : () => onTap!.call(device, connected),
      onLongPress: onLongPress == null ? null : () => onLongPress!.call(device, connected),
      onSecondaryTapDown: onSecondaryTapDown,
      child: Row(
        children: [
          DevicePlatformIcon(
            platform: PlatformType(device.type),
            isConnected: showConnectedAccent,
          ),
          SizedBox(width: context.cSpacings.sp3),
          Expanded(child: _buildDeviceInfo(context)),
          SizedBox(width: context.cSpacings.sp2),
          _buildProtocolColumn(context),
        ],
      ),
    );
  }

  /// 名称行 + 平台名/状态副行；两行分置信息区上下两端。
  Widget _buildDeviceInfo(BuildContext context) {
    final colors = context.appColors;
    final offline = isPaired && !isConnected;
    return _buildSpreadColumn(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Flexible(
              child: Text(
                device.displayName,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                  height: 1.2,
                  color: offline ? colors.muted : colors.ink,
                ),
              ),
            ),
          ],
        ),
        _buildMetaRow(context),
      ],
    );
  }

  /// 平台名与连接中/重连中、版本不兼容提示；空间不足时允许换行。
  Widget _buildMetaRow(BuildContext context) {
    final colors = context.appColors;
    final showConnectionBadge = isPaired && !isConnected;
    return Wrap(
      spacing: context.cSpacings.sp1 + 2,
      runSpacing: 2,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Text(
          device.type,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: 12,
            height: 1.2,
            color: colors.muted,
          ),
        ),
        if (showConnectionBadge)
          if (isReconnecting)
            DeviceConnectionBadge(
              label: l10n.devicePageReconnecting,
              color: colors.muted,
            )
          else if (isConnecting)
            DeviceConnectionBadge(
              label: l10n.connecting,
              color: colors.muted,
            ),
        if (!isVersionCompatible) _buildIncompatibleMark(context),
      ],
    );
  }

  /// 版本不兼容提示：点击查看双方版本区间，图标尺寸对齐行内 xs 说明按钮。
  Widget _buildIncompatibleMark(BuildContext context) {
    return InkWell(
      onTap: () {
        dialogManager.tips(
          context,
          text: l10n.notCompatibleDialogText(
            _effectiveMinVersion.name,
            _effectiveMinVersion.code,
            selfVersion.name,
            selfVersion.code,
          ),
        );
      },
      borderRadius: BorderRadius.circular(4),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.info_outline,
            color: Colors.orange,
            size: context.cControls.iconXs,
          ),
          const SizedBox(width: 2),
          Flexible(
            child: Text(
              l10n.notCompatible,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: Colors.orange,
                fontSize: 11,
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// 右侧协议连接列：上图标、下协议文案分置信息区上下两端；发现卡与已配对卡均展示。
  Widget _buildProtocolColumn(BuildContext context) {
    final colors = context.appColors;
    return _buildSpreadColumn(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Icon(
          _statusIconData,
          color: colors.muted,
          size: 16,
        ),
        Text(
          _statusLabel,
          maxLines: 1,
          style: TextStyle(
            color: colors.muted,
            fontSize: 12,
            height: 1.1,
          ),
        ),
      ],
    );
  }

  /// 设备卡片两行信息列：两行贴上下两端排布，行间留白由信息区最小高度决定。
  Widget _buildSpreadColumn({
    required CrossAxisAlignment crossAxisAlignment,
    required List<Widget> children,
  }) {
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: deviceCardInfoMinHeight),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        crossAxisAlignment: crossAxisAlignment,
        children: children,
      ),
    );
  }

  /// 未连接时统一显示离线图标，连接后按协议区分。
  IconData get _statusIconData {
    if (!isConnected) {
      return Icons.cloud_off_outlined;
    }
    switch (protocol) {
      case .server:
        return Icons.flash_on_rounded;
      case .webdav:
        return Icons.cloud_queue_rounded;
      case .s3:
        return Icons.cloud_done_outlined;
      case .direct:
        return Icons.router_outlined;
    }
  }

  /// 离线文案与协议名称。
  String get _statusLabel {
    if (!isConnected) {
      return l10n.disconnected;
    }
    return deviceProtocolLabel(protocol);
  }
}
