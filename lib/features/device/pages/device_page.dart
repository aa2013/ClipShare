import 'dart:async';

import 'package:clipshare/core/constants/app_constants.dart';
import 'package:clipshare/core/constants/platform_constants.dart';
import 'package:clipshare/core/database/app_database_provider.dart';
import 'package:clipshare/core/database/tables/device.dart';
import 'package:clipshare/core/runtime/app_state/app_state_provider.dart';
import 'package:clipshare/core/services/device/device_provider.dart';
import 'package:clipshare/core/services/device/events/device_discovery_event.dart';
import 'package:clipshare/core/services/device/events/device_lifecycle_event.dart';
import 'package:clipshare/core/services/device/local_device_info.dart';
import 'package:clipshare/core/services/device/local_device_info_provider.dart';
import 'package:clipshare/core/services/transport/enums/msg_type.dart';
import 'package:clipshare/core/services/transport/socket/discovery/discovery_provider.dart';
import 'package:clipshare/core/services/transport/socket/session/reconnect_provider.dart';
import 'package:clipshare/core/services/transport/socket/session/session_provider.dart';
import 'package:clipshare/core/services/transport/storage/storage_provider.dart';
import 'package:clipshare/core/settings/device/device_paried_filter_status.dart';
import 'package:clipshare/core/settings/device/device_settings_provider.dart';
import 'package:clipshare/core/settings/forward/forward_server_status.dart';
import 'package:clipshare/core/settings/forward/forward_settings_provider.dart';
import 'package:clipshare/features/device/widgets/network_address_dialog.dart';
import 'package:clipshare/features/home/providers/drawer_provider.dart';
import 'package:clipshare/l10n/l10n.dart';
import 'package:clipshare/shared/enums/config_key.dart';
import 'package:clipshare/shared/extensions/context_extension.dart';
import 'package:clipshare/shared/extensions/number_extension.dart';
import 'package:clipshare/shared/extensions/platform_extension.dart';
import 'package:clipshare/shared/extensions/string_extension.dart';
import 'package:clipshare/shared/models/dialog_actions.dart';
import 'package:clipshare/shared/utils/consumer_wrapper.dart';
import 'package:clipshare/shared/utils/crypto.dart';
import 'package:clipshare/shared/utils/dialog.dart';
import 'package:clipshare/shared/utils/log.dart';
import 'package:clipshare/shared/utils/toast.dart';
import 'package:clipshare/shared/widgets/base/empty_content.dart';
import 'package:clipshare/shared/widgets/base/loading_dots.dart';
import 'package:clipshare/shared/widgets/base/tiny_segmented_control.dart';
import 'package:clipshare_ui/clipshare_ui.dart';
import 'package:drift/drift.dart' show Value;
import 'package:flutter/material.dart';
import 'package:flutter_material_design_icons/flutter_material_design_icons.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_staggered_grid_view/flutter_staggered_grid_view.dart';

import '../utils/device_grid.dart';
import '../widgets/add_device_dialog.dart';
import '../widgets/device_card.dart';
import '../widgets/device_detail_drawer.dart';
import '../widgets/device_platform_icon.dart';
import '../widgets/device_scan_card.dart';
import '../widgets/pairing_pin_dialog.dart';

class DevicePage extends ConsumerStatefulWidget {
  const DevicePage({super.key});

  @override
  ConsumerState<ConsumerStatefulWidget> createState() => _DevicePageState();
}

class _DevicePageState extends ConsumerState<DevicePage> with TickerProviderStateMixin {
  static const tag = 'DevicePage';
  late AnimationController rotationController;
  var rotationReverse = false;
  late Animation<double> animation;
  StreamSubscription<DeviceDiscoveryEvent>? _discoveryEventsSubscription;
  DeviceNotifier get deviceNotifier => ref.read(deviceProvider.notifier);
  SessionNotifier get sessionNotifier => ref.read(sessionProvider.notifier);
  DeviceState get deviceState => ref.read(deviceProvider).requireValue;

  @override
  void initState() {
    rotationController = AnimationController(
      vsync: this,
      duration: 4.s,
    );

    setRotationAnimation();
    // 通过设备发现生命周期事件驱动动画，避免页面状态与发现令牌状态分叉。
    _discoveryEventsSubscription = deviceNotifier.discoveryEvents.listen(_onDiscoveryEvent);
    super.initState();
  }

  /// 根据当前方向更新发现按钮的旋转动画。
  void setRotationAnimation() {
    final anim = Tween<double>(
      begin: 0.0,
      end: 1 * (rotationReverse ? -1 : 1),
    ).animate(rotationController);
    animation = anim;
  }

  /// 根据发现生命周期事件启动或停止按钮动画。
  void _onDiscoveryEvent(DeviceDiscoveryEvent event) {
    if (!mounted) {
      return;
    }
    if (event is DeviceDiscoveryStarted) {
      rotationReverse = !rotationReverse;
      setRotationAnimation();
      rotationController.repeat();
    }
    else if (event is DeviceDiscoveryFinished) {
      rotationController.stop();
      rotationController.reset();
    }
  }

  @override
  Widget build(BuildContext context) {
    final sp = context.cSpacings;
    return ListView(
      padding: EdgeInsets.fromLTRB(sp.sp4, sp.sp3, sp.sp4, sp.sp4),
      children: [
        _buildPairedSection(context),
        SizedBox(height: sp.sp4),
        _buildDiscoverySection(context),
        if (context.isCompactScreen) ...[
          SizedBox(height: sp.sp3),
          _buildLocalAddressEntry(context),
        ],
      ],
    );
  }

  /// 我的设备：分区标题 + 筛选 + 设备卡片网格。
  Widget _buildPairedSection(BuildContext context) {
    final sp = context.cSpacings;
    final pairedList = ref.watch(deviceProvider.select((state) => state.requireValue.pairedList));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _buildPairedHeader(context, pairedList.length),
        SizedBox(height: sp.sp2),
        if (pairedList.isEmpty)
          const EmptyContent()
        else
          consumerWrapper(renderPairedList),
      ],
    );
  }

  /// 我的设备分区头：标题与筛选始终同一行。
  Widget _buildPairedHeader(BuildContext context, int count) {
    final sp = context.cSpacings;
    final title = _buildSectionTitle(
      context,
      icon: Icons.devices_rounded,
      title: l10n.devicePageMyDevicesTitle,
      count: count,
    );
    final filters = _buildFilterControl(context);
    return Row(
      children: [
        title,
        SizedBox(width: sp.sp2),
        Expanded(
          child: Align(
            alignment: Alignment.centerRight,
            child: filters,
          ),
        ),
      ],
    );
  }

  /// 分区标题：图标 + 标题 + 小号计数；计数为 0 时不展示。
  Widget _buildSectionTitle(
    BuildContext context, {
    required IconData icon,
    required String title,
    required int count,
    Color? iconColor,
  }) {
    final theme = Theme.of(context);
    final sp = context.cSpacings;
    final colors = context.appColors;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(
          icon,
          size: 18,
          color: iconColor ?? colors.ink2,
        ),
        SizedBox(width: sp.sp1 + 1),
        Text(
          title,
          style: theme.textTheme.titleSmall?.copyWith(
            fontWeight: FontWeight.w600,
            color: colors.ink,
          ),
        ),
        if (count > 0) ...[
          SizedBox(width: sp.sp2),
          Text(
            count.toString(),
            style: theme.textTheme.bodySmall?.copyWith(color: colors.muted),
          ),
        ],
      ],
    );
  }

  /// 已配对设备筛选：仅展示状态图标，文案走 Tooltip。
  Widget _buildFilterControl(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = context.isDarkMode;
    final filterStatus = ref.watch(deviceSettingsProvider.select((state) => state.requireValue.pairedStatusFilter));
    final selectedIndex = DevicePairedStatusFilter.values.indexOf(filterStatus);
    return TinySegmentedControl(
      initialSelected: selectedIndex,
      selectedIndex: selectedIndex,
      options: DevicePairedStatusFilter.values.map((status) {
        return CTooltip(
          message: status.label,
          child: InkWell(
            mouseCursor: SystemMouseCursors.click,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: Icon(status.icon, size: 15),
            ),
          ),
        );
      }).toList(),
      onSelected: (index) async {
        await _setPairedFilter(DevicePairedStatusFilter.values[index]);
      },
      contentPadding: const EdgeInsets.symmetric(vertical: 4, horizontal: 0),
      segmentSpacing: 2,
      padding: EdgeInsets.zero,
      backgroundColor: isDark ? theme.cardTheme.color ?? theme.colorScheme.surfaceBright : null,
      selectedBackgroundColor: isDark ? theme.colorScheme.primary.withValues(alpha: 0.20) : null,
      selectedColor: isDark ? theme.colorScheme.onSurface : Colors.blue,
      unselectedColor: theme.colorScheme.onSurface.withValues(alpha: isDark ? 0.62 : 0.70),
    );
  }

  /// 保存筛选后等待异步配置重建完成，避免后续读取到旧值。
  Future<void> _setPairedFilter(DevicePairedStatusFilter filter) async {
    final db = ref.read(appDbProvider).requireValue;
    await db.configDao.addOrUpdate(ConfigKey.devicePairedStatusFilter, filter.name);
    final _ = await ref.refresh(deviceSettingsProvider.future);
  }

  /// 发现设备：分区标题/操作 + 发现卡片网格。
  Widget _buildDiscoverySection(BuildContext context) {
    final sp = context.cSpacings;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _buildDiscoveryHeader(context),
        SizedBox(height: sp.sp2),
        consumerWrapper(renderDiscoveryList),
      ],
    );
  }

  /// 发现分区头：宽屏单行，小屏拆成标题行与操作行。
  Widget _buildDiscoveryHeader(BuildContext context) {
    final sp = context.cSpacings;
    final discovering = ref.watch(discoveryProvider);
    final forwardStatus = ref.watch(appStateProvider.select((state) => state.forwardServerStatus));
    final forwardEnabled = ref.watch(forwardSettingsProvider.select((state) => state.requireValue.enable));
    final count = ref.watch(deviceProvider.select((state) => state.requireValue.discoveryList.length));
    final title = _buildSectionTitle(
      context,
      icon: Icons.online_prediction_rounded,
      iconColor: discovering ? Colors.blueGrey : null,
      title: l10n.devicePageDiscoverDevicesTitle,
      count: count,
    );
    final relayStatus = forwardEnabled
        ? CTooltip(
            message: '${l10n.devicePageForwardServerText} · ${forwardStatus.label}',
            child: Icon(
              Icons.hub_rounded,
              size: 14,
              color: forwardStatus.color,
            ),
          )
        : null;
    final actions = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _buildDiscoveryAction(
          tooltip: l10n.devicePageRediscoverTooltip,
          icon: ExcludeSemantics(
            child: RotationTransition(
              turns: animation,
              child: const Icon(
                Icons.sync,
                size: 18,
              ),
            ),
          ),
          onPressed: () {
            final discovery = ref.read(discoveryProvider.notifier);
            if (discovering) {
              discovery.restartDiscoveryDevices();
            } else {
              discovery.startDiscoveryDevices(manual: true);
            }
          },
        ),
        _buildDiscoveryAction(
          tooltip: l10n.devicePageManuallyTooltip,
          icon: const Icon(
            Icons.add,
            size: 18,
          ),
          onPressed: () {
            dialogManager.open(context, const AddDeviceDialog(), dismissible: false);
          },
        ),
        if (discovering)
          _buildDiscoveryAction(
            tooltip: l10n.devicePageStopDiscoveringTooltip,
            icon: const Icon(
              Icons.stop,
              size: 18,
            ),
            onPressed: () {
              final discovery = ref.read(discoveryProvider.notifier);
              discovery.stopDiscoveryDevices();
            },
          ),
      ],
    );
    final status = Align(
      alignment: Alignment.centerRight,
      child: consumerWrapper(renderDeviceDiscoveryStatus),
    );
    return Row(
      children: [
        title,
        if (relayStatus != null) ...[
          SizedBox(width: sp.sp2),
          relayStatus,
        ],
        SizedBox(width: sp.sp1),
        actions,
        SizedBox(width: sp.sp2),
        Expanded(child: status),
      ],
    );
  }

  /// 发现分区头中的紧凑图标按钮。
  Widget _buildDiscoveryAction({
    required String tooltip,
    required Widget icon,
    required VoidCallback onPressed,
  }) {
    return CTooltip(
      message: tooltip,
      child: IconButton(
        onPressed: onPressed,
        icon: icon,
        mouseCursor: SystemMouseCursors.click,
        visualDensity: VisualDensity.compact,
        padding: EdgeInsets.zero,
        constraints: const BoxConstraints(
          minWidth: 32,
          minHeight: 32,
        ),
      ),
    );
  }

  /// 查看本机 IP 入口，仅小屏展示；大屏由侧栏二维码入口打开。
  Widget _buildLocalAddressEntry(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        TextButton(
          onPressed: () => showNetworkAddressDialog(context),
          child: Row(
            children: [
              const Icon(
                MdiIcons.web,
                size: 20,
              ),
              const SizedBox(
                width: 5,
              ),
              Text(l10n.showLocalIpAddress),
            ],
          ),
        ),
      ],
    );
  }

  Widget renderDeviceDiscoveryStatus(BuildContext context, WidgetRef ref) {
    final deviceDiscoveryStatus = ref.watch(appStateProvider.select((state) => state.deviceDiscoveryStatus));
    if (deviceDiscoveryStatus.isNullOrEmpty) {
      return const SizedBox.shrink();
    }
    return Padding(
      padding: const EdgeInsets.only(right: 15, left: 10),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: LoadingDots(text: Text(deviceDiscoveryStatus!)),
      ),
    );
  }

  /// 渲染已配对设备列表，并根据筛选状态构造全部设备卡片。
  Widget renderPairedList(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(deviceSettingsProvider).requireValue;
    final deviceState = ref.watch(deviceProvider).requireValue;
    final filteredDevices = getFilteredPairedList(settings.pairedStatusFilter, deviceState);
    if (filteredDevices.isEmpty) {
      return const EmptyContent();
    }
    final selfVersion = ref.read(localDeviceInfoProvider).requireValue.appVersion;
    final registry = deviceState.registry;
    final reconnectingGuids = ref.watch(reconnectProvider);
    final connectingGuids = ref.watch(deviceConnectingProvider);
    final cards = filteredDevices
        .map((device) {
          final connected = registry.getProtocol(device.guid) != null;
          final protocol = registry.getProtocol(device.guid) ?? .direct;
          return DeviceCard(
            device: device,
            isPaired: true,
            isConnected: connected,
            protocol: protocol,
            targetVersion: registry.getVersion(device.guid),
            minVersion: registry.getMinVersion(device.guid),
            selfVersion: selfVersion,
            selfMinVersion: minVersion,
            isReconnecting: reconnectingGuids.contains(device.guid),
            isConnecting: connectingGuids.contains(device.guid),
            onTap: (value, _) => _onDeviceCardTap(value),
            onLongPress: (value, connected) => _onDeviceCardLongPress(value, connected),
            onSecondaryTapDown: (details) => _showDeviceMenu(device, details.globalPosition),
          );
        })
        .toList(growable: false);
    return renderGridView(cards);
  }

  /// 渲染发现列表；发现为空时显示扫描占位卡。
  Widget renderDiscoveryList(BuildContext context, WidgetRef ref) {
    final discoveryList = ref.watch(deviceProvider.select((state) => state.requireValue.discoveryList));
    if (discoveryList.isEmpty) {
      return renderGridView([const DeviceScanCard()]);
    }
    final selfVersion = ref.read(localDeviceInfoProvider).requireValue.appVersion;
    final cards = discoveryList
        .map((devInfo) {
          final storedDevice = deviceState.getStoredById(devInfo.guid);
          final displayDevice =
              storedDevice ??
              Device(
                guid: devInfo.guid,
                devName: devInfo.name,
                uid: 0,
                type: devInfo.type.value,
                isPaired: false,
              );
          final registry = deviceState.registry;
          final protocol = registry.getProtocol(displayDevice.guid) ?? .direct;
          return DeviceCard(
            device: displayDevice,
            isPaired: false,
            isConnected: true,
            protocol: protocol,
            targetVersion: registry.getVersion(displayDevice.guid),
            minVersion: registry.getMinVersion(displayDevice.guid),
            selfVersion: selfVersion,
            selfMinVersion: minVersion,
            onTap: (_, __) => _requestPairing(devInfo, context),
          );
        })
        .toList(growable: false);
    return renderGridView(cards);
  }

  /// 按可用宽度排列设备卡片，恒定多列。
  Widget renderGridView(List<Widget> cards) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = resolveDeviceGridColumns(constraints.maxWidth);
        return MasonryGridView.count(
          physics: const NeverScrollableScrollPhysics(),
          crossAxisCount: columns,
          mainAxisSpacing: deviceCardGridGap,
          crossAxisSpacing: deviceCardGridGap,
          shrinkWrap: true,
          padding: EdgeInsets.zero,
          itemCount: cards.length,
          itemBuilder: (context, index) => cards[index],
        );
      },
    );
  }

  /// 按当前偏好将已配对设备分为全部、在线和离线三类。
  List<Device> getFilteredPairedList(DevicePairedStatusFilter filter, DeviceState deviceState) {
    switch (filter) {
      case .all:
        return deviceState.pairedList;
      case .online:
        return deviceState.onlineAndPairedList;
      case .offline:
        final pairedList = deviceState.pairedList;
        final onlineIds = deviceState.onlineAndPairedList.map((device) => device.guid).toSet();
        return pairedList.where((device) => !onlineIds.contains(device.guid)).toList();
    }
  }

  /// 保存设备自定义名称，并刷新 Riverpod 设备状态
  Future<void> _showRenameDialog(BuildContext context, Device device) async {
    DialogController? dlgCtl;
    dlgCtl = dialogManager.open(
      context,
      _DeviceRenameDialog(
        device: device,
        onClose: () => dlgCtl?.close(),
        onSave: (name) => deviceNotifier.addOrUpdate(
          device.copyWith(customName: Value(name)),
        ),
      ),
    );
    await dlgCtl.future;
  }

  /// 桌面端点击设备卡片打开详情抽屉。
  void _onDeviceCardTap(Device device) {
    if (!isDesktop || !mounted) return;
    _openDeviceDrawer(device.guid);
  }

  /// 移动端长按设备卡片时显示底部操作面板。
  void _onDeviceCardLongPress(Device device, bool isConnected) {
    if (!isMobile || !mounted) return;
    _showBottomDetailSheet(device, isConnected);
  }

  /// 将设备详情推入现有抽屉栈；关闭时恢复默认抽屉宽度。
  void _openDeviceDrawer(String guid) {
    final drawer = ref.read(drawerProvider);
    final drawerNotifier = ref.read(drawerProvider.notifier);
    drawer.controller.push(
      DeviceDetailDrawer(
        deviceGuid: guid,
        onRename: (device) => unawaited(_showRenameDialog(context, device)),
        onToggleConnection: (device) => unawaited(_toggleDeviceConnection(device)),
        onSync: _syncDevice,
        onUnpair: (device) => unawaited(_unpairDevice(device, onCompleted: _closeDrawer)),
      ),
      () {
        drawerNotifier.resetWidth();
        return true;
      },
    );
  }

  /// 关闭当前设备抽屉。
  void _closeDrawer() {
    final controller = ref.read(drawerProvider).controller;
    if (controller.isEmpty) {
      return;
    }
    unawaited(controller.popWithAnimation());
  }

  /// 已配对卡片右键菜单：动作与抽屉底栏保持一致。
  void _showDeviceMenu(Device device, Offset globalPosition) {
    final state = deviceState;
    final protocol = state.registry.getProtocol(device.guid);
    final connected = protocol != null;
    final entries = <CMenuEntry>[
      CMenuEntry.item(
        label: l10n.rename,
        icon: const Icon(Icons.edit_note),
        onTap: () => unawaited(_showRenameDialog(context, device)),
      ),
      CMenuEntry.item(
        label: connected ? l10n.devicePageDisconnect : l10n.devicePageReconnect,
        icon: Icon(connected ? Icons.link_off : Icons.link),
        onTap: () => unawaited(_toggleDeviceConnection(device)),
      ),
      CMenuEntry.item(
        label: l10n.devicePageUnpairedButtonText,
        icon: const Icon(Icons.block_flipped),
        danger: true,
        onTap: () => unawaited(_unpairDevice(device)),
      ),
      if (connected) const CMenuEntry.separator(),
      if (connected)
        CMenuEntry.item(
          label: l10n.syncData,
          icon: const Icon(Icons.sync_rounded),
          onTap: () => _syncDevice(device),
        ),
    ];
    unawaited(CContextMenuPanel.show(context, globalPosition: globalPosition, entries: entries));
  }

  /// 切换连接状态：在线断开，离线重连或连接。
  Future<void> _toggleDeviceConnection(Device device, {VoidCallback? onCompleted}) async {
    final state = deviceState;
    final protocol = state.registry.getProtocol(device.guid);
    final connected = protocol != null;
    final resolvedProtocol = protocol ?? .direct;
    final baseInfo = BaseDeviceInfo.fromDevice(device);
    if (connected) {
      if (resolvedProtocol.isSocket) {
        await sessionNotifier.disconnectDevice(baseInfo, true, manual: true);
      } else {
        ref.read(storageProvider.notifier).disconnectDevice(device.guid, manual: true);
      }
    } else if (resolvedProtocol.isSocket) {
      unawaited(_reconnectWithFeedback(device));
    } else {
      ref.read(storageProvider.notifier).connectDevice(device.guid);
    }
    if (mounted) {
      onCompleted?.call();
    }
  }

  /// 请求补数同步，保持现有提示与行为。
  void _syncDevice(Device device) {
    toast.success(context, l10n.syncingData);
    sessionNotifier.requestMissingData(device.guid);
  }

  /// 取消配对；网络类协议同时通知对端。
  Future<void> _unpairDevice(Device device, {VoidCallback? onCompleted}) async {
    final confirmed = await _confirmForget(context);
    if (!confirmed || !mounted) {
      return;
    }
    final state = deviceState;
    final protocol = state.registry.getProtocol(device.guid);
    final connected = protocol != null;
    final resolvedProtocol = protocol ?? .direct;
    final baseInfo = BaseDeviceInfo.fromDevice(device);
    if (resolvedProtocol.isSocket) {
      await sessionNotifier.forgetDevice(baseInfo);
      if (connected) {
        try {
          await sessionNotifier.sendData(baseInfo, MsgType.forgetDev, {}, false);
        } catch (err, stack) {
          logger.debug(tag, 'send forgetDev failed. device=${baseInfo.guid}, $err $stack');
        }
      }
    } else {
      await deviceNotifier.confirmPairingState(
        device: device,
        localIsPaired: false,
        remoteIsPaired: false,
        protocol: resolvedProtocol,
        manual: true,
      );
    }
    if (mounted) {
      onCompleted?.call();
    }
  }

  /// 小屏底部弹窗：展示设备信息与重命名、连接切换、取消配对、同步操作。
  Future<void> _showBottomDetailSheet(Device device, bool isConnected) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      clipBehavior: Clip.antiAlias,
      builder: (sheetContext) {
        return SafeArea(
          child: SizedBox(
            height: 200,
            child: Padding(
              padding: const EdgeInsets.all(5),
              child: Column(
                children: [
                  Expanded(
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        DevicePlatformIcon(
                          platform: PlatformType(device.type),
                          isConnected: isConnected,
                          size: 58,
                        ),
                        const SizedBox(width: 10),
                        Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(device.displayName, style: const TextStyle(fontSize: 25)),
                            Text(device.address ?? '', style: const TextStyle(fontSize: 18)),
                          ],
                        ),
                      ],
                    ),
                  ),
                  Row(
                    children: [
                      Expanded(
                        child: _detailAction(
                          icon: Icons.edit_note_rounded,
                          label: l10n.rename,
                          onTap: () {
                            Navigator.pop(sheetContext);
                            _showRenameDialog(context, device);
                          },
                        ),
                      ),
                      Expanded(
                        child: _detailAction(
                          icon: isConnected ? Icons.link_off : Icons.link,
                          label: isConnected ? l10n.devicePageDisconnect : l10n.devicePageReconnect,
                          onTap: () async {
                            await _toggleDeviceConnection(
                              device,
                              onCompleted: () {
                                if (sheetContext.mounted) {
                                  Navigator.pop(sheetContext);
                                }
                              },
                            );
                          },
                        ),
                      ),
                      Expanded(
                        child: _detailAction(
                          icon: Icons.block_flipped,
                          label: l10n.devicePageUnpairedButtonText,
                          onTap: () async {
                            await _unpairDevice(
                              device,
                              onCompleted: () {
                                if (sheetContext.mounted) {
                                  Navigator.pop(sheetContext);
                                }
                              },
                            );
                          },
                        ),
                      ),
                      if (isConnected)
                        Expanded(
                          child: _detailAction(
                            icon: Icons.sync_rounded,
                            label: l10n.syncData,
                            onTap: () {
                              _syncDevice(device);
                              if (sheetContext.mounted) {
                                Navigator.pop(sheetContext);
                              }
                            },
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  /// 异步执行一次手动重连，完成后按连接状态提示成功或失败
  Future<void> _reconnectWithFeedback(Device device) async {
    final reconnectNotifier = ref.read(reconnectProvider.notifier);
    await reconnectNotifier.reconnectOnce(device.guid);
    if (!mounted) {
      return;
    }
    final registry = deviceState.registry;
    if (registry.getProtocol(device.guid) != null) {
      toast.success(
        context,
        l10n.deviceReconnectSuccess(device.displayName),
      );
    } else {
      toast.error(
        context,
        l10n.deviceReconnectFailed(device.displayName),
      );
    }
  }

  /// 构造详情面板中的统一操作按钮。
  Widget _detailAction({required IconData icon, required String label, required VoidCallback onTap}) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 5),
        child: Column(children: [Icon(icon), Text(label)]),
      ),
    );
  }

  /// 显示取消配对确认框
  Future<bool> _confirmForget(BuildContext context) async {
    var confirmed = false;
    final dialog = await dialogManager.tips(
      context,
      text: l10n.devicePageUnpairedDialogContent,
      actions: DialogActions(
        cancel: const DialogAction(),
        confirm: DialogAction(onPressed: () => confirmed = true),
      ),
    );
    await dialog?.future;
    return confirmed;
  }

  /// 向发现设备发起配对请求并显示六位验证码输入框。
  /// 配对结果由弹窗自身监听生命周期事件处理：成功关闭弹窗，失败清空重输。
  Future<void> _requestPairing(BaseDeviceInfo device, BuildContext context) async {
    final sessions = sessionNotifier;
    await sessions.sendData(device, MsgType.reqPairing, {}, false);
    if (!context.mounted) {
      return;
    }

    DialogController? dlgCtl;
    dlgCtl = dialogManager.open(
      context,
      PairingPinDialog(
        onClose: () => dlgCtl?.close(),
        pairingResults: deviceNotifier.lifecycleEvents
            .where((event) {
              if (event is! DevicePaired) {
                return false;
              }
              return event.device.guid == device.guid;
            })
            .cast<DevicePaired>(),
        cancelSignal: deviceNotifier.lifecycleEvents
            .where((event) {
              if (event is! DevicePairingCanceled) {
                return false;
              }
              return event.device.guid == device.guid;
            })
            .cast<DevicePairingCanceled>(),
        onSendCode: (code) => sessions.sendData(
          device,
          MsgType.pairing,
          {'code': CryptoUtil.toMD5(code)},
          false,
        ),
        onCancel: () => sessions.cancelPairing(device),
      ),
      dismissible: false,
    );
    await dlgCtl.future;
  }

  @override
  void dispose() {
    _discoveryEventsSubscription?.cancel();
    rotationController.dispose();
    super.dispose();
  }
}

/// 设备重命名弹窗：自身管理输入控制器，保存成功后才关闭。
class _DeviceRenameDialog extends StatefulWidget {
  final Device device;

  /// 保存自定义名称，返回是否保存成功。
  final Future<bool> Function(String name) onSave;

  /// 关闭弹窗回调
  final VoidCallback onClose;

  const _DeviceRenameDialog({
    required this.device,
    required this.onSave,
    required this.onClose,
  });

  @override
  State<_DeviceRenameDialog> createState() => _DeviceRenameDialogState();
}

class _DeviceRenameDialogState extends State<_DeviceRenameDialog> {
  late final TextEditingController _controller = TextEditingController(
    text: widget.device.customName ?? '',
  );

  /// 保存请求进行中，期间禁止重复提交与取消。
  var _saving = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  /// 保存自定义名称；保存成功前保持弹窗打开。
  Future<void> _save() async {
    if (_saving) return;
    setState(() => _saving = true);
    final success = await widget.onSave.call(_controller.text.trim());
    if (success && context.mounted) {
      widget.onClose();
    } else {
      if (mounted) {
        setState(() => _saving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(l10n.rename),
      content: SizedBox(
        width: 300,
        child: TextField(
          autofocus: true,
          controller: _controller,
          decoration: InputDecoration(
            label: Text(l10n.pleaseInput),
            border: const OutlineInputBorder(),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _saving ? null : widget.onClose,
          child: Text(l10n.dialogCancelText),
        ),
        TextButton(
          onPressed: _saving ? null : _save,
          child: Text(l10n.save),
        ),
      ],
    );
  }
}
