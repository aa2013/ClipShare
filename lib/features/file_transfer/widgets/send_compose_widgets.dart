import 'dart:math';

import 'package:clipshare/core/constants/app_constants.dart';
import 'package:clipshare/core/database/tables/device.dart';
import 'package:clipshare/core/services/device/device_provider.dart';
import 'package:clipshare/core/services/device/local_device_info_provider.dart';
import 'package:clipshare/features/device/widgets/device_platform_icon.dart';
import 'package:clipshare/features/file_transfer/providers/send_compose_provider.dart';
import 'package:clipshare/l10n/l10n.dart';
import 'package:clipshare/shared/extensions/platform_extension.dart';
import 'package:clipshare/shared/utils/dialog.dart';
import 'package:clipshare_ui/clipshare_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// 平铺设备 chip 上限；超出的设备收进「更多」选择弹窗。
const int _chipLimit = 3;

/// chip 内设备名单行最大宽度，避免长名称把 chip 撑出窗口。
const double _chipLabelMaxWidth = 150;

/// 「更多」chip 上溢选提示点的边长。
const double _overflowDotSize = 6;

/// 设备选择弹窗中的平台图标尺寸。
const double _pickerDeviceIconSize = 28;

/// 发送组区头：标题加右侧可选操作区。
class SendSectionHead extends StatelessWidget {
  final String text;
  final Widget? trailing;

  const SendSectionHead({
    super.key,
    required this.text,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    return Row(
      children: [
        Expanded(
          child: Text(
            text,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: colors.ink,
            ),
          ),
        ),
        if (trailing != null) trailing!,
      ],
    );
  }
}

/// 接收设备 chip 区：平铺前几个设备，其余收进「更多」选择弹窗。
class SendDeviceChips extends ConsumerWidget {
  const SendDeviceChips({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.appColors;
    final sp = context.cSpacings;
    final deviceState = ref.watch(deviceProvider).value;
    final localDeviceInfo = ref.watch(localDeviceInfoProvider).value;
    final devices = deviceState != null && localDeviceInfo != null
        ? deviceState.getCompatibleOnlinePairedList(
            selfVersion: localDeviceInfo.appVersion,
            selfMinVersion: minVersion,
          )
        : const <Device>[];
    if (devices.isEmpty) {
      return Padding(
        padding: EdgeInsets.symmetric(vertical: sp.sp3),
        child: Text(
          l10n.noOnlineDevices,
          style: TextStyle(fontSize: 12, color: colors.faint),
        ),
      );
    }
    final compose = ref.watch(sendComposeProvider);
    final composeNotifier = ref.read(sendComposeProvider.notifier);
    final selectedDevIds = compose.selectedDevIds;
    final visible = devices.take(_chipLimit).toList(growable: false);
    final overflowSelected = devices.skip(_chipLimit).any((dev) => selectedDevIds.contains(dev.guid));
    return Padding(
      padding: EdgeInsets.only(top: sp.sp1, bottom: sp.sp2),
      child: Wrap(
        spacing: sp.sp2,
        runSpacing: sp.sp2,
        children: [
          for (final dev in visible)
            CChip(
              selected: selectedDevIds.contains(dev.guid),
              leading: Icon(resolveDeviceIcon(PlatformType(dev.type))),
              onTap: () => composeNotifier.toggleDevice(dev.guid),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: _chipLabelMaxWidth),
                child: Text(
                  dev.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ),
          if (devices.length > _chipLimit)
            CChip(
              selected: overflowSelected,
              leading: const Icon(Icons.add),
              label: l10n.more,
              trailing: overflowSelected ? const _OverflowDot() : null,
              onTap: () => _openDevicePicker(context, ref, deviceState, devices),
            ),
        ],
      ),
    );
  }

  /// 「更多」设备选择弹窗：复用通用选择器展示兼容设备，确认后整体替换选中集合。
  Future<void> _openDevicePicker(
    BuildContext context,
    WidgetRef ref,
    DeviceState? deviceState,
    List<Device> devices,
  ) async {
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
                  sub: deviceState?.registry.getProtocol(dev.guid)?.label,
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
    if (!context.mounted || picked == null) {
      return;
    }
    composeNotifier.setSelectedDevices(picked!);
  }
}

/// 「更多」chip 的溢选提示点。
class _OverflowDot extends StatelessWidget {
  const _OverflowDot();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: _overflowDotSize,
      height: _overflowDotSize,
      decoration: BoxDecoration(
        color: context.appColors.brand,
        shape: BoxShape.circle,
      ),
    );
  }
}

/// 发送动作条：左侧本地选择，右侧提交；无文件或未选设备时提交禁用。
/// 两个按钮按可用宽度均分，长翻译下按钮内文字省略，不撑出窗口。
class SendComposeActions extends StatelessWidget {
  final VoidCallback onChoose;
  final VoidCallback onSubmit;
  final bool canSubmit;

  /// 是否展示右侧提交按钮；小屏发送由悬浮按钮承担，这里隐藏。
  final bool showSubmit;

  const SendComposeActions({
    super.key,
    required this.onChoose,
    required this.onSubmit,
    required this.canSubmit,
    this.showSubmit = true,
  });

  @override
  Widget build(BuildContext context) {
    final sp = context.cSpacings;
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Flexible(
          child: CButton(
            size: .sm,
            tone: .plain,
            leading: const Icon(Icons.folder_open),
            onPressed: onChoose,
            child: Flexible(
              child: Text(
                l10n.chooseFromLocal,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ),
        ),
        if (showSubmit) ...[
          SizedBox(width: sp.sp2),
          Flexible(
            child: CButton(
              size: .sm,
              leading: Transform.rotate(
                angle: -45 * (pi / 180),
                child: const Icon(Icons.send),
              ),
              onPressed: canSubmit ? onSubmit : null,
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
      ],
    );
  }
}
