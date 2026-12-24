import 'dart:async';

import 'package:clipshare/core/database/dao/device_dao.dart';
import 'package:clipshare/core/database/dao/operation_record_dao.dart';
import 'package:clipshare/core/database/tables/device.dart';
import 'package:clipshare/core/database/tables/operation_record.dart';
import 'package:clipshare/core/extensions/ref_extension.dart';
import 'package:clipshare/core/runtime/snowflake/id_provider.dart';
import 'package:clipshare/core/services/device/events/device_discovery_event.dart';
import 'package:clipshare/core/services/device/local_device_info.dart';
import 'package:clipshare/core/services/device/local_device_info_provider.dart';
import 'package:clipshare/core/services/transport/message_sync/sync_push_provider.dart';
import 'package:clipshare/shared/enums/transport_protocol.dart';
import 'package:clipshare/shared/models/app/version.dart';
import 'package:clipshare/shared/utils/log.dart';
import 'package:clipshare/shared/utils/snowflake.dart';
import 'package:drift/drift.dart';
import 'package:flutter/foundation.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'device_pairing_confirm_result.dart';
import 'device_registry.dart';
import 'events/device_lifecycle_event.dart';

part 'device_provider.g.dart';

/// 设备状态模型
@immutable
class DeviceState {
  /// 已存储的设备信息，guid -> 设备
  final Map<String, Device> _storedDevices;

  /// 发现的设备信息（未存储） guid -> 设备
  final Map<String, BaseDeviceInfo> _discoveryDevices;

  /// 设备注册中心
  final DeviceRegistry registry;

  /// 本机设备展示对象（未命中缓存且为本机设备时返回）
  final Device self;

  /// 本机设备 id（用于判断请求的 id 是否本机设备）
  final String _selfId;

  ///发现的设备列表
  List<BaseDeviceInfo> get discoveryList => _discoveryDevices.values.toList(growable: false);

  /// 已配对设备列表
  List<Device> get pairedList => _storedDevices.values.where((dev) => dev.isPaired).toList();

  ///在线列表
  List<BaseDeviceInfo> get onlineList {
    final list = [...discoveryList];
    list.addAll(pairedList.map(BaseDeviceInfo.fromDevice));
    return list.where((dev) => registry.getProtocol(dev.guid) != null).toList();
  }

  ///在线且已配对列表
  List<Device> get onlineAndPairedList => pairedList.where((dev) => registry.getProtocol(dev.guid) != null).toList();

  /// 在线、已配对且版本与本机兼容的设备列表，发送设备候选统一按此过滤。
  List<Device> getCompatibleOnlinePairedList({
    required AppVersion selfVersion,
    required AppVersion selfMinVersion,
  }) {
    return onlineAndPairedList
        .where(
          (dev) => isDeviceVersionCompatible(
            targetVersion: registry.getVersion(dev.guid),
            targetMinVersion: registry.getMinVersion(dev.guid),
            selfVersion: selfVersion,
            selfMinVersion: selfMinVersion,
          ),
        )
        .toList(growable: false);
  }

  ///离线且已配对列表
  List<Device> get offlineAndPairedList => pairedList.where((dev) => registry.getProtocol(dev.guid) == null).toList();

  ///本机已存储的设备列表（含取消配对的）
  List<Device> get storedList => _storedDevices.values.toList(growable: false);

  /// 本机置首的设备列表：本机在前，其余按存储顺序排列。
  ///
  /// 选择类界面统一按此顺序展示设备分组；本机已在存储列表时不重复出现。
  List<Device> get selfFirstList {
    return [
      self,
      ...storedList.where((dev) => dev.guid != _selfId),
    ];
  }

  const DeviceState({
    required this._storedDevices,
    required this._discoveryDevices,
    required this.registry,
    required this.self,
    required this._selfId,
  });

  DeviceState copyWith({
    Map<String, Device>? storedDevices,
    Map<String, BaseDeviceInfo>? discoveryDevices,
    DeviceRegistry? registry,
    Device? self,
    String? selfId,
  }) {
    return DeviceState(
      storedDevices: storedDevices ?? _storedDevices,
      discoveryDevices: discoveryDevices ?? _discoveryDevices,
      registry: registry ?? this.registry,
      self: self ?? this.self,
      selfId: selfId ?? _selfId,
    );
  }

  /// 判定是否已经存储该设备
  bool hasStored(String id){
    return getStoredById(id) != null;
  }

  /// 获取指定设备；未命中缓存时本机设备返回自身，否则返回未知设备占位
  Device? getStoredById(String id) {
    if (_storedDevices.containsKey(id)) {
      return _storedDevices[id]!;
    }
    return id == _selfId ? self : null;
  }

  /// 获取指定设备的展示名
  String? getStoredName(String id) => getStoredById(id)?.displayName;

  /// 设备 id -> 展示名 映射
  Map<String, String> toStoredIdNameMap() => {
    for (final e in _storedDevices.entries) e.key: e.value.displayName,
  };
}

@Riverpod(keepAlive: true)
class DeviceNotifier extends _$DeviceNotifier {
  static const tag = 'DeviceProvider';

  /// 运行态配对来源优先级，仅用于配对状态仲裁，不暴露给调用方
  final _pairingSources = <String, _PairingSourceState>{};

  /// 已存储的设备列表
  final _storedDevices = <String, Device>{};

  /// 已发现的设备列表
  final _discoveryDevices = <String, BaseDeviceInfo>{};

  ///设备协议注册表
  final _registry = DeviceRegistry();

  DeviceDao get _deviceDao => ref.deviceDao;

  OperationRecordDao get _opRecordDao => ref.operationRecordDao;

  SyncPushNotifier get _syncPushNotifier => ref.read(syncPushProvider.notifier);

  Snowflake get _idGenerator => ref.read(idProvider);

  BaseDeviceInfo get _baseDevInfo => ref.read(localDeviceInfoProvider).requireValue.baseDeviceInfo;

  Device get _self => ref.read(localDeviceInfoProvider).requireValue.self;

  ///设备连接生命周期事件
  final _lifecycleEvents = StreamController<DeviceLifecycleEvent>.broadcast();

  Stream<DeviceLifecycleEvent> get lifecycleEvents => _lifecycleEvents.stream;

  ///设备发现生命周期事件
  final _discoveryEvents = StreamController<DeviceDiscoveryEvent>.broadcast();

  Stream<DeviceDiscoveryEvent> get discoveryEvents => _discoveryEvents.stream;

  @override
  Future<DeviceState> build() async {
    final lst = await _deviceDao.getAllDevices();
    _storedDevices.clear();
    _storedDevices.addEntries(lst.map((dev) => MapEntry(dev.guid, dev)));
    return DeviceState(
      storedDevices: _storedDevices,
      discoveryDevices: _discoveryDevices,
      registry: _registry,
      self: _self,
      selfId: _baseDevInfo.guid,
    );
  }

  Future<bool> addOrUpdate(Device device) async {
    var value = await _deviceDao.getById(device.guid);
    var success = false;
    if (value == null) {
      success = await _deviceDao.add(device) > 0;
    } else {
      success = await _deviceDao.updateDevice(device) > 0;
    }
    if (success) {
      _storedDevices[device.guid] = device;
      //移除发现记录
      _discoveryDevices.remove(device.guid);
      _updateState();
    }
    return success;
  }

  /// 更新设备自定义名称并生成同步操作记录，供其他设备更新展示名。
  Future<bool> renameDevice(Device device, String customName) async {
    final updated = device.copyWith(customName: Value(customName));
    final success = await addOrUpdate(updated);
    if (!success) {
      return false;
    }
    final opRecord = newOperationRecord(
      _idGenerator,
      _baseDevInfo,
      .device,
      .update,
      device.guid,
    );
    await _opRecordDao.add(opRecord);
    await _syncPushNotifier.pushRecord(opRecord);
    return true;
  }

  Future<bool> remove(String devId) async {
    final cnt = await _deviceDao.remove(devId) ?? 0;
    final success = cnt > 0;
    if (success) {
      _pairingSources.remove(devId);
      _storedDevices.remove(devId);
      _updateState();
    }
    return success;
  }

  void _updateState() {
    state = AsyncData(
      DeviceState(
        storedDevices: _storedDevices,
        discoveryDevices: _discoveryDevices,
        registry: _registry,
        self: _self,
        selfId: _baseDevInfo.guid,
      ),
    );
  }

  //region events
  void emitLifecycleEvent(DeviceLifecycleEvent event) {
    if (event is DeviceConnected) {
      final id = event.device.guid;
      //未存储该设备
      final storedDevice = _storedDevices[id];
      if (storedDevice == null || !storedDevice.isPaired) {
        _discoveryDevices[id] = event.device;
      }
    } else if (event is DeviceDisconnected) {
      final id = event.deviceId;
      _discoveryDevices.remove(id);
    } else if (event is DeviceForgotten) {
      final id = event.device.guid;
      // 设备仍在线且为 socket 协议时移入发现列表，允许重新配对
      if (_registry.getProtocol(id)?.isSocket ?? false) {
        _discoveryDevices[id] = event.device;
      }
    }
    _lifecycleEvents.add(event);
    _updateState();
  }

  void emitDiscoveryEvent(DeviceDiscoveryEvent event) {
    _discoveryEvents.add(event);
  }

  //endregion

  /// 统一确认设备配对状态，避免不同传输服务各自直接写 isPaired 造成状态打架。
  Future<DevicePairingConfirmResult> confirmPairingState({
    required Device device,
    required bool localIsPaired,
    required bool remoteIsPaired,
    required TransportProtocol protocol,
    bool manual = false,
  }) async {
    final nextPaired = localIsPaired && remoteIsPaired;
    final devId = device.guid;
    final previous = _pairingSources[devId];
    final nextPriority = _pairingPriority(protocol);

    // 手动状态用于挡住 storage 自恢复，但有效 socket 仍可用实时配对状态覆盖。
    final previousBlocks = previous != null && (previous.priority > nextPriority || (previous.manual && !protocol.isSocket));
    if (!manual && previousBlocks) {
      logger.info(tag, '!manual && previousBlocks');
      return DevicePairingConfirmResult(
        accepted: false,
        isPaired: _storedDevices[devId]?.isPaired ?? previous.isPaired,
        changed: false,
      );
    }

    final existing = await _deviceDao.getById(devId);
    final merged = (existing ?? device).copyWith(
      devName: device.devName.isEmpty ? existing?.devName : device.devName,
      type: device.type.isEmpty ? existing?.type : device.type,
      address: Value(device.address ?? existing?.address ?? protocol.name),
      internalAddress: Value(
        device.internalAddress ?? existing?.internalAddress,
      ),
      isPaired: nextPaired,
    );
    final changed = existing?.isPaired != nextPaired;
    final success = await addOrUpdate(merged);
    if (!success) {
      logger.info(tag, 'confirmPairingState addOrUpdate false');
      return DevicePairingConfirmResult(
        accepted: false,
        isPaired: existing?.isPaired ?? false,
        changed: false,
      );
    }
    _pairingSources[devId] = _PairingSourceState(
      priority: nextPriority,
      isPaired: nextPaired,
      manual: manual,
    );
    return DevicePairingConfirmResult(
      accepted: true,
      isPaired: nextPaired,
      changed: changed,
      device: merged,
    );
  }

  /// 设备连接断开后，移除该协议来源的运行态优先级，允许 storage 在无 socket 时恢复可信配对。
  /// [force] 为 true 时强制清除（含 manual 配对来源），用于 socket 会话关闭后允许存储接管。
  void clearPairingSource(
    String devId,
    TransportProtocol protocol, {
    bool force = false,
  }) {
    final previous = _pairingSources[devId];
    if (previous == null) {
      return;
    }
    if (!force && (previous.manual || previous.priority != _pairingPriority(protocol))) {
      return;
    }
    _pairingSources.remove(devId);
  }
}

class _PairingSourceState {
  final int priority;
  final bool isPaired;
  final bool manual;

  const _PairingSourceState({
    required this.priority,
    required this.isPaired,
    this.manual = false,
  });
}

int _pairingPriority(TransportProtocol protocol) {
  if (protocol.isSocket) return 2;
  return 1;
}

/// 远端设备与本机版本是否兼容：
/// 本机版本不低于远端最低要求版本，且远端版本不低于本机最低兼容版本。
/// 任一端版本信息缺失时视为兼容。
bool isDeviceVersionCompatible({
  required AppVersion? targetVersion,
  required AppVersion? targetMinVersion,
  required AppVersion selfVersion,
  required AppVersion selfMinVersion,
}) {
  final targetMin = targetMinVersion;
  final targetMax = targetVersion;
  if (targetMin == null || targetMax == null) {
    return true;
  }
  return targetMin <= selfVersion && targetMax >= selfMinVersion;
}
