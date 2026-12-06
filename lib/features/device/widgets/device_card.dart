import 'package:clipshare/core/database/tables/device.dart';
import 'package:clipshare/l10n/l10n.dart';
import 'package:clipshare/shared/enums/transport_protocol.dart';
import 'package:clipshare/shared/extensions/number_extension.dart';
import 'package:clipshare/shared/extensions/platform_extension.dart';
import 'package:clipshare/shared/models/version.dart';
import 'package:clipshare/shared/utils/dialog.dart';
import 'package:clipshare_ui/clipshare_ui.dart';
import 'package:flutter/material.dart';

import 'device_platform_icon.dart';

/// 设备卡片：左侧平台图标、中间名称/平台名与状态、右侧协议连接信息。
class DeviceCard extends StatelessWidget {
  /// 卡片展示的设备，发现列表与已配对列表共用。
  final Device device;
  final void Function(Device device, bool connected)? onTap;
  final void Function(Device device, bool connected)? onLongPress;
  final ValueChanged<Device> onRenameButtonClicked;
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
    required this.onRenameButtonClicked,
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

  /// 版本区间是否覆盖本机版本；缺少任一端版本时视为兼容。
  bool get isVersionCompatible {
    final targetMin = minVersion;
    final targetMax = targetVersion;
    if (targetMin == null || targetMax == null) {
      return true;
    }
    return targetMin <= selfVersion && targetMax >= selfVersion;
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

  /// 名称行 + 平台名/状态副行。
  Widget _buildDeviceInfo(BuildContext context) {
    final colors = context.appColors;
    final offline = isPaired && !isConnected;
    return Column(
      mainAxisSize: MainAxisSize.min,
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
            if (isPaired) ...[
              SizedBox(width: context.cSpacings.sp1),
              CTooltip(
                message: l10n.rename,
                child: IconButton(
                  onPressed: () => onRenameButtonClicked(device),
                  icon: const Icon(Icons.edit_note, size: 16),
                  visualDensity: VisualDensity.compact,
                  constraints: const BoxConstraints(
                    minWidth: 24,
                    minHeight: 24,
                  ),
                  padding: EdgeInsets.zero,
                ),
              ),
            ],
          ],
        ),
        SizedBox(height: context.cSpacings.sp1 / 2),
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
            _SpinningBadge(
              label: l10n.devicePageReconnecting,
              color: colors.muted,
            )
          else if (isConnecting)
            _SpinningBadge(
              label: l10n.connecting,
              color: colors.muted,
            ),
        if (!isVersionCompatible) _buildIncompatibleMark(context),
      ],
    );
  }

  /// 版本不兼容提示：点击查看双方版本区间。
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
          const Icon(
            Icons.info_outline,
            color: Colors.orange,
            size: 14,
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

  /// 右侧协议连接列：上图标、下协议文案；发现卡与已配对卡均展示。
  Widget _buildProtocolColumn(BuildContext context) {
    final colors = context.appColors;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Icon(
          _statusIconData,
          color: colors.muted,
          size: 16,
        ),
        SizedBox(height: context.cSpacings.sp1 + 2),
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

  /// 未连接时统一显示离线图标，连接后按协议区分。
  IconData get _statusIconData {
    if (!isConnected) {
      return Icons.cloud_off_outlined;
    }
    switch (protocol) {
      case TransportProtocol.server:
        return Icons.flash_on_rounded;
      case TransportProtocol.webdav:
        return Icons.cloud_queue_rounded;
      case TransportProtocol.s3:
        return Icons.cloud_done_outlined;
      case TransportProtocol.direct:
        return Icons.router_outlined;
    }
  }

  /// 离线文案与协议名称。
  String get _statusLabel {
    if (!isConnected) {
      return l10n.disconnected;
    }
    switch (protocol) {
      case TransportProtocol.server:
        return l10n.forward;
      case TransportProtocol.webdav:
        return TransportProtocol.webdav.name.toUpperCase();
      case TransportProtocol.s3:
        return TransportProtocol.s3.name.toUpperCase();
      case TransportProtocol.direct:
        return l10n.directConnect;
    }
  }
}

/// 平台名旁的"连接中/重连中"提示，同步图标约 3 秒一圈。
class _SpinningBadge extends StatefulWidget {
  /// 徽标文案
  final String label;

  /// 文案与图标颜色
  final Color color;

  const _SpinningBadge({required this.label, required this.color});

  @override
  State<StatefulWidget> createState() => _SpinningBadgeState();
}

class _SpinningBadgeState extends State<_SpinningBadge> with SingleTickerProviderStateMixin {
  late final _rotationController = AnimationController(
    vsync: this,
    duration: 3.s,
  )..repeat();

  @override
  void dispose() {
    _rotationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final color = widget.color;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        RotationTransition(
          turns: _rotationController,
          child: Icon(
            Icons.sync,
            size: 12,
            color: color,
          ),
        ),
        const SizedBox(width: 3),
        Flexible(
          child: Text(
            widget.label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: color,
              fontSize: 11,
              height: 1.1,
            ),
          ),
        ),
      ],
    );
  }
}
