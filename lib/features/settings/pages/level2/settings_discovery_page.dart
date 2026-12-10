import 'dart:io';

import 'package:clipshare/core/constants/network_constants.dart' as net;
import 'package:clipshare/core/database/app_database_provider.dart';
import 'package:clipshare/core/extensions/multi_select_dialog_extension.dart';
import 'package:clipshare/core/services/device/local_device_info_provider.dart';
import 'package:clipshare/core/services/transport/socket/session/session_provider.dart';
import 'package:clipshare/core/settings/discovery/discovery_settings_provider.dart';
import 'package:clipshare/features/history/widgets/copy_icon_button.dart';
import 'package:clipshare/features/settings/pages/settings_section_view_base.dart';
import 'package:clipshare/features/settings/widgets/card/setting_card.dart';
import 'package:clipshare/features/settings/widgets/card/setting_card_group.dart';
import 'package:clipshare/features/settings/widgets/card/setting_entry.dart';
import 'package:clipshare/l10n/l10n.dart';
import 'package:clipshare/shared/extensions/number_extension.dart';
import 'package:clipshare/shared/extensions/string_extension.dart';
import 'package:clipshare/shared/utils/dialog.dart';
import 'package:clipshare/shared/utils/network_util.dart';
import 'package:clipshare/shared/utils/toast.dart';
import 'package:clipshare/shared/widgets/dialogs/multi_select_dialog.dart';
import 'package:clipshare/shared/widgets/dialogs/text_edit_dialog.dart';
import 'package:clipshare_ui/clipshare_ui.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

class SettingsDiscoveryPage extends SettingsSectionView {
  const SettingsDiscoveryPage({super.key, super.embedded}) : super(section: .discovery);

  @override
  List<Widget> buildCards(BuildContext context, WidgetRef ref) {
    return [
      SettingCardGroup(
        showHeader: showGroupHeader,
        groupName: l10n.discoveringSettingsGroupName,
        icon: const Icon(Icons.wifi),
        cardList: buildSettingEntries(context, ref),
      ),
    ];
  }

  @override
  List<SettingEntry> buildSettingEntries(BuildContext context, WidgetRef ref) {
    final localDevice = ref.watch(localDeviceInfoProvider).requireValue;
    final discoverySettings = ref.watch(discoverySettingsProvider).requireValue;
    final configDao = ref.read(appDbProvider).requireValue.configDao;
    final deviceId = localDevice.baseDeviceInfo.guid;
    final localName = localDevice.localName;
    return [
      SettingCard(
        searchKeys: const [
          .discoveringSettingsLocalDeviceName,
          .copyDeviceId,
          .modifyDeviceName,
        ],
        title: Row(
          children: [
            Text(
              l10n.discoveringSettingsLocalDeviceName,
              maxLines: 1,
            ),
            const SizedBox(width: 5),
            CopyIconButton(
              onClick: () {
                HapticFeedback.mediumImpact();
                Clipboard.setData(
                  ClipboardData(text: deviceId),
                );
                toast.success(
                  context,
                  l10n.discoveringSettingsDeviceNameCopyTip,
                );
              },
              tooltip: l10n.copyDeviceId,
            ),
          ],
        ),
        description: Text(
          'id: $deviceId',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        value: localName,
        action: (v) => Text(v),
        onTap: () {
          dialogManager.open(
            context,
            TextEditDialog(
              title: l10n.modifyDeviceName,
              labelText: l10n.deviceName,
              initStr: localName,
              onOk: (str) async {
                await configDao.addOrUpdate(.localName, str);
                final _ = await ref.refresh(localDeviceInfoProvider.future);
                if (context.mounted) {
                  toast.success(
                    context,
                    l10n.modifyDeviceNameCompletedTooltip,
                  );
                }
              },
            ),
          );
        },
      ),
      SettingCard(
        searchKeys: const [
          .port,
          .discoveringSettingsPortDesc,
          .modifyPort,
        ],
        title: Text(
          l10n.port,
          maxLines: 1,
        ),
        description: Text(
          l10n.discoveringSettingsPortDesc(net.port.toString()),
        ),
        value: discoverySettings.port,
        action: (v) => Text(v.toString()),
        onTap: () {
          dialogManager.open(
            context,
            TextEditDialog(
              title: l10n.modifyPort,
              labelText: l10n.port,
              initStr: discoverySettings.port.toString(),
              verify: (str) {
                var port = int.tryParse(str);
                if (port == null) return false;
                return port >= 0 && port <= 65535;
              },
              errorText: l10n.modifyPortErrorText,
              onOk: (str) async {
                final _ = str.toInt();
                await configDao.addOrUpdate(.port, str);
                final _ = await ref.refresh(discoverySettingsProvider.future);
                if (context.mounted) {
                  toast.success(
                    context,
                    l10n.discoveringSettingsModifyPortCompletedTooltip,
                  );
                }
              },
            ),
          );
        },
      ),
      SettingCard(
        searchKeys: const [
          .allowDiscovering,
          .discoveringSettingsAllowDiscoveringDesc,
        ],
        title: Text(
          l10n.allowDiscovering,
          maxLines: 1,
        ),
        description: Text(l10n.discoveringSettingsAllowDiscoveringDesc),
        value: discoverySettings.allowDiscovery,
        action: (v) => CSwitch(
          value: v,
          onChanged: (checked) async {
            await HapticFeedback.mediumImpact();
            await configDao.addOrUpdate(.allowDiscover, checked.toString());
            final _ = await ref.refresh(discoverySettingsProvider.future);
            final sessionNotifier = ref.read(sessionProvider.notifier);
            sessionNotifier.disconnectAllConnections(true);
            return true;
          },
        ),
      ),
      SettingCard(
        searchKeys: const [
          .discoveringSettingsOnlyForwardDiscoveringTitle,
          .discoveringSettingsOnlyForwardDiscoveringDesc,
        ],
        title: Text(
          l10n.discoveringSettingsOnlyForwardDiscoveringTitle,
          maxLines: 1,
        ),
        description: Text(l10n.discoveringSettingsOnlyForwardDiscoveringDesc),
        value: discoverySettings.onlyForwardMode,
        action: (v) => CSwitch(
          value: v,
          onChanged: (checked) async {
            await HapticFeedback.mediumImpact();
            await configDao.addOrUpdate(.onlyForwardMode, checked.toString());
            final _ = await ref.refresh(discoverySettingsProvider.future);
            if (!checked) {
              return true;
            }
            final sessionNotifier = ref.read(sessionProvider.notifier);
            sessionNotifier.disconnectAllConnections();
            return true;
          },
        ),
        show: (v) => !kReleaseMode,
      ),
      SettingCard(
        searchKeys: const [
          .discoveringSettingsHeartbeatIntervalTitle,
          .discoveringSettingsHeartbeatIntervalDesc,
          .discoveringSettingsHeartbeatIntervalTooltip,
        ],
        title: Row(
          children: [
            Text(
              l10n.discoveringSettingsHeartbeatIntervalTitle,
              maxLines: 1,
            ),
            const SizedBox(
              width: 5,
            ),
            CTooltip(
              message: l10n.discoveringSettingsHeartbeatIntervalTooltip,
              child: GestureDetector(
                child: const MouseRegion(
                  cursor: SystemMouseCursors.click,
                  child: Icon(
                    Icons.info_outline,
                    color: Colors.blueGrey,
                    size: 15,
                  ),
                ),
                onTap: () {
                  dialogManager.tips(
                    context,
                    text: l10n.discoveringSettingsHeartbeatIntervalDialogContent,
                  );
                },
              ),
            ),
          ],
        ),
        description: Text(l10n.discoveringSettingsHeartbeatIntervalDesc),
        value: discoverySettings.heartbeatInterval,
        action: (v) => Text(v <= 0 ? l10n.dontDetect : '${v}s'),
        onTap: () {
          dialogManager.open(
            context,
            TextEditDialog(
              title: l10n.discoveringSettingsModifyHeartbeatDialogTitle,
              labelText: l10n.discoveringSettingsModifyHeartbeatDialogInputLabel,
              initStr: "${discoverySettings.heartbeatInterval <= 0 ? '' : discoverySettings.heartbeatInterval}",
              verify: (str) {
                final value = int.tryParse(str);
                return value != null;
              },
              errorText: l10n.discoveringSettingsModifyHeartbeatDialogInputErrorText,
              onOk: (str) async {
                final interval = str.toInt();
                await configDao.addOrUpdate(.heartbeatInterval, interval.toString());
                // 配置变更由心跳服务统一监听并重建定时器
                final _ = await ref.refresh(discoverySettingsProvider.future);
              },
            ),
          );
        },
      ),
      SettingCard(
        searchKeys: const [
          .syncAutoCloseSettingTitle,
          .syncAutoCloseSettingDesc,
        ],
        title: Text(
          l10n.syncAutoCloseSettingTitle,
          maxLines: 1,
        ),
        description: Text(l10n.syncAutoCloseSettingDesc),
        value: discoverySettings.autoCloseConnAfterScreenOff,
        show: (v) => Platform.isAndroid,
        action: (v) {
          return CSwitch(
            value: v,
            onChanged: (checked) async {
              await HapticFeedback.mediumImpact();
              await configDao.addOrUpdate(
                .autoCloseConnAfterScreenOff,
                checked.toString(),
              );
              final _ = await ref.refresh(discoverySettingsProvider.future);
              return true;
            },
          );
        },
      ),
      SettingCard(
        searchKeys: const [
          .enableAutoSyncOnScreenOpenedTitle,
          .enableAutoSyncOnScreenOpenedDesc,
        ],
        title: Text(
          l10n.enableAutoSyncOnScreenOpenedTitle,
          maxLines: 1,
        ),
        description: Text(l10n.enableAutoSyncOnScreenOpenedDesc),
        value: discoverySettings.enableAutoSyncOnScreenOpened,
        show: (v) => Platform.isAndroid,
        action: (v) {
          return CSwitch(
            value: v,
            onChanged: (checked) async {
              await HapticFeedback.mediumImpact();
              await configDao.addOrUpdate(.enableAutoSyncOnScreenOpened, checked.toString());
              final _ = await ref.refresh(discoverySettingsProvider.future);
              return true;
            },
          );
        },
      ),
      SettingCard(
        searchKeys: const [
          .keepConnectionsOnNetworkSwitchTitle,
          .keepConnectionsOnNetworkSwitchDesc,
        ],
        title: Text(
          l10n.keepConnectionsOnNetworkSwitchTitle,
          maxLines: 1,
        ),
        description: Text(l10n.keepConnectionsOnNetworkSwitchDesc),
        value: discoverySettings.keepConnectionsOnNetworkSwitch,
        action: (v) {
          return CSwitch(
            value: v,
            onChanged: (checked) async {
              await HapticFeedback.mediumImpact();
              await configDao.addOrUpdate(.keepConnectionsOnNetworkSwitch, checked.toString());
              final _ = await ref.refresh(discoverySettingsProvider.future);
              return true;
            },
          );
        },
      ),
      SettingCard(
        searchKeys: const [
          .onlyManualDiscoverySubNetSettingTitle,
          .onlyManualDiscoverySubNetSettingDesc,
        ],
        title: Text(
          l10n.onlyManualDiscoverySubNetSettingTitle,
          maxLines: 1,
        ),
        description: Text(l10n.onlyManualDiscoverySubNetSettingDesc),
        value: discoverySettings.onlyManualDiscoverySubNet,
        action: (v) {
          return CSwitch(
            value: v,
            onChanged: (checked) async {
              await HapticFeedback.mediumImpact();
              await configDao.addOrUpdate(.onlyManualDiscoverySubNet, checked.toString());
              final _ = await ref.refresh(discoverySettingsProvider.future);
              return true;
            },
          );
        },
      ),
      SettingCard(
        searchKeys: const [
          .noDiscoveryIfsSettingTitle,
          .noDiscoveryIfsSettingDesc,
        ],
        title: Text(
          l10n.noDiscoveryIfsSettingTitle,
          maxLines: 1,
        ),
        description: Text(l10n.noDiscoveryIfsSettingDesc),
        value: discoverySettings.noDiscoveryIfs,
        action: (v) {
          return CButton(
            label: l10n.configure,
            onPressed: () async {
              final interfaces = await NetworkUtil.listInterfaces();
              if (!context.mounted) {
                return;
              }
              if (interfaces.isEmpty) {
                late final DialogController dialog;
                dialog = dialogManager.open(
                  context,
                  CDialogPanel(
                    title: l10n.noDiscoveryIfsSettingTitle,
                    // 正文宽度 280，加上面板左右内边距正好容纳空态块。
                    maxWidth: 320,
                    body: SizedBox(
                      width: 280,
                      height: 180,
                      child: CEmpty(text: l10n.emptyData),
                    ),
                    actions: [
                      CButton(
                        onPressed: () {
                          dialog.close();
                        },
                        label: l10n.dialogConfirmText,
                      ),
                    ],
                  ),
                );
                return;
              }
              final selections = interfaces.map((itf) {
                var showTextList = [itf.name];
                var ipList = itf.addresses.where((address) => address.type == InternetAddressType.IPv4).map((address) => address.address);
                showTextList.addAll(ipList);
                return CheckboxData(value: itf.name, text: showTextList.join('\n'));
              }).toList();
              DialogController? dialog;
              dialog = showMultiSelectDialog(
                context: context,
                dismissable: true,
                onSelected: (List<String> values) async {
                  await Future.delayed(100.ms);
                  await configDao.addOrUpdate(.noDiscoveryIfs, values.join(','));
                  final _ = await ref.refresh(discoverySettingsProvider.future);
                  await dialog!.close();
                },
                defaultValues: discoverySettings.noDiscoveryIfs,
                minSelectedCnt: 0,
                selections: selections,
                textStyle: const TextStyle(fontSize: 13),
                title: l10n.noDiscoveryIfsSettingTitle,
              );
            },
          );
        },
      ),
    ];
  }
}
