import 'dart:async';

import 'dart:math';

import 'package:clipshare/core/constants/app_constants.dart';
import 'package:clipshare/core/database/app_database.dart';
import 'package:clipshare/core/database/dao/device_dao.dart';
import 'package:clipshare/core/extensions/ref_extension.dart';
import 'package:clipshare/core/services/clipboard/clipboard_source_provider.dart';
import 'package:clipshare/core/services/device/device_pairing_provider.dart';
import 'package:clipshare/core/services/device/device_provider.dart';
import 'package:clipshare/core/services/device/events/device_lifecycle_event.dart';
import 'package:clipshare/core/services/device/local_device_info.dart';
import 'package:clipshare/core/services/device/local_device_info_provider.dart';
import 'package:clipshare/core/services/notify/notify_provider.dart';
import 'package:clipshare/core/services/rules/rules_provider.dart';
import 'package:clipshare/core/services/transport/file/models/protocol/direct_file_msg.dart';
import 'package:clipshare/core/services/transport/file/receiver/file_receiver_provider.dart';
import 'package:clipshare/core/services/transport/heartbeat/transport_heartbeat_provider.dart';
import 'package:clipshare/core/services/transport/message_sender/message_sender.dart';
import 'package:clipshare/core/services/transport/message_sender/message_sender_provider.dart';
import 'package:clipshare/core/services/transport/message_sync/message_sync_provider.dart';
import 'package:clipshare/core/services/transport/message_sync/sync_push_provider.dart';
import 'package:clipshare/core/services/transport/message_sync/sync_receive_dispatcher_provider.dart';
import 'package:clipshare/core/services/transport/socket/forward/forward_server_provider.dart';
import 'package:clipshare/core/services/transport/socket/session/device_connection_queue.dart';
import 'package:clipshare/core/services/transport/socket/session/device_socket_session_store.dart';
import 'package:clipshare/core/services/transport/socket/session/reconnect_provider.dart';
import 'package:clipshare/core/settings/sync/sync_settings.dart';
import 'package:clipshare/core/settings/sync/sync_settings_provider.dart';
import 'package:clipshare/l10n/l10n.dart';
import 'package:clipshare/shared/constants/ui_constants.dart';
import 'package:clipshare/shared/constants/version_constants.dart';
import 'package:clipshare/shared/enums/sync_source.dart';
import 'package:clipshare/shared/enums/transport_protocol.dart';
import 'package:clipshare/shared/exceptions/device_connect_exception.dart';
import 'package:clipshare/shared/exceptions/device_not_connected_exception.dart';
import 'package:clipshare/shared/extensions/number_extension.dart';
import 'package:clipshare/shared/extensions/string_extension.dart';
import 'package:clipshare/shared/models/app/version.dart';
import 'package:clipshare/shared/utils/crypto.dart';
import 'package:clipshare/shared/utils/dialog.dart';
import 'package:clipshare/shared/utils/log.dart';
import 'package:clipshare/shared/utils/parallerl_task.dart';
import 'package:clipshare/shared/utils/toast.dart';
import 'package:clipshare_ui/clipshare_ui.dart';
import 'package:collection/collection.dart';
import 'package:material_ui/material_ui.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../client/socket/secure_socket_client.dart';
import '../../enums/msg_type.dart';
import '../../models/message_data.dart';

part 'session_message_handler.dart';

part 'session_provider.g.dart';

/// 设备会话的公开入口。
@Riverpod(keepAlive: true)
class SessionNotifier extends _$SessionNotifier implements MessageSender {
  static const tag = 'SessionNotifier';
  static const _socketHeartbeatTaskName = 'socket-ping';
  final DeviceSocketSessionStore sessions = DeviceSocketSessionStore();
  late final DeviceConnectionQueue connectionQueue;
  bool _disposed = false;
  final Map<String, Future<bool>> _inFlightConnectionRequests = {};
  final Set<String> _pendingPairingAddresses = {};

  /// 每个发起配对请求的设备的弹窗与通知状态，devId -> 请求状态。
  final Map<String, _PairingRequestState> _pairingRequests = {};

  TransportHeartbeatNotifier get _heartbeatNotifier => ref.read(transportHeartbeatProvider.notifier);

  DevicePairingCodeNotifier get _deviceParingCodeNotifier => ref.read(devicePairingCodeProvider.notifier);

  NotifyNotifier get _notifyNotifier => ref.read(notifyProvider.notifier);

  ForwardServerNotifier get _forwardServer => ref.read(forwardServerProvider.notifier);

  ReconnectNotifier get _reconnectNotifier => ref.read(reconnectProvider.notifier);

  DeviceNotifier get _deviceNotifier => ref.read(deviceProvider.notifier);

  DeviceState get _deviceState => ref.read(deviceProvider).requireValue;

  LocalDeviceInfo get _localDeviceInfo => ref.read(localDeviceInfoProvider).requireValue;

  BaseDeviceInfo get _self => _localDeviceInfo.baseDeviceInfo;

  DeviceDao get _deviceDao => ref.deviceDao;

  MessageSenderNotifier get _messageSender => ref.read(messageSenderProvider.notifier);

  SyncSettings get _syncSettings => ref.read(syncSettingsProvider).requireValue;

  RulesExecutorNotifier get _rulesExecutor => ref.read(rulesExecutorProvider.notifier);

  @override
  void build() {
    connectionQueue = DeviceConnectionQueue(
      processor: processCandidate,
      idleTtl: const Duration(seconds: 15),
    );
    // onDispose 内禁止再使用 ref.read，心跳入口需提前取好。
    final heartbeat = _heartbeatNotifier;
    registerHeartbeatTask();
    startHeartbeatTest();
    ref.onDispose(() {
      _disposed = true;
      connectionQueue.close();
      heartbeat.unregisterTask(_socketHeartbeatTaskName);
    });
  }

  /// 注册并启动会话集合的统一 Socket 心跳任务。
  void registerHeartbeatTask() {
    _heartbeatNotifier.registerTask(
      TransportHeartbeatTask(
        name: _socketHeartbeatTaskName,
        shouldRun: () => true,
        onTick: (trigger) {
          if (trigger == .timer && sessions.isEmpty) {
            return;
          }
          if (trigger == .timer) {
            logger.debug(tag, 'send ping');
          }
          _messageSender.sendToAll(.ping, {}, onlyPaired: false);
        },
        onStop: (reason) {
          if (reason != .screenOffAutoClose) return;
          // 息屏到期时断开所有连接并停止中转服务存活判断。
          logger.debug(tag, '屏幕关闭时间已到，断开所有连接和心跳测试');
          disconnectAllConnections();
          _forwardServer.stopHeartbeatWatch();
        },
      ),
    );
  }

  /// 开始会话心跳检测。
  void startHeartbeatTest() => _heartbeatNotifier.start(_socketHeartbeatTaskName);

  /// 停止会话心跳检测。
  void stopHeartbeatTest() => _heartbeatNotifier.stop(_socketHeartbeatTaskName);

  /// 判断设备是否在线；会话集合是在线状态的唯一来源。
  bool isOnline(String devId, bool requiredPaired) => sessions.isOnline(devId, requiredPaired: requiredPaired);

  /// 返回设备当前会话是否使用中转连接。
  bool isUseForward(String devId) => sessions.get(devId)?.socket.isForwardMode ?? false;

  /// 探测设备在线状态。
  Future<bool> testIsOnline(String devId, {bool autoReconnect = true}) async {
    final session = sessions.get(devId);
    if (session == null) return false;
    if (await session.socket.testOnline()) return true;
    await closeSession(
      devId,
      session.socket,
      reason: 'online probe failed',
      autoReconnect: autoReconnect,
    );
    return false;
  }

  /// 断开设备连接。
  Future<bool> disconnectDevice(BaseDeviceInfo dev, bool backSend, {bool manual = false}) async {
    final session = sessions.get(dev.guid);
    if (session == null) return false;
    await closeSession(
      dev.guid,
      session.socket,
      reason: 'disconnect',
      autoReconnect: false,
      sendDisconnect: backSend,
      manual: manual,
    );
    return true;
  }

  /// 断开全部设备连接；仅断开未配对连接时保留中转控制连接。
  void disconnectAllConnections([bool onlyNotPaired = false]) {
    if (!onlyNotPaired) {
      unawaited(_forwardServer.disConnectForwardServer());
    }
    for (final session in sessions.snapshot()) {
      if (onlyNotPaired && session.isPaired) {
        continue;
      }
      unawaited(disconnectDevice(session.dev, true));
    }
  }

  /// 处理一个连接候选；连接逻辑由直连 Provider 提供，队列和会话状态由本 Provider 持有。
  /// 提交连接候选到会话串行队列。
  Future<bool> submitCandidate(DeviceConnectionRequest request) {
    final guid = request.expectedDevId;
    DeviceConnectingNotifier? connecting;
    if (guid != null) {
      // 目标设备明确时先标记"连接中"，覆盖排队、探活和握手的完整过程。
      final notifier = ref.read(deviceConnectingProvider.notifier);
      notifier.mark(guid);
      connecting = notifier;
    }
    final running = _inFlightConnectionRequests[request.workerKey];
    if (running != null) {
      return running;
    }
    final future = connectionQueue.enqueue(request);
    _inFlightConnectionRequests[request.workerKey] = future;
    future.whenComplete(() {
      if (identical(_inFlightConnectionRequests[request.workerKey], future)) {
        _inFlightConnectionRequests.remove(request.workerKey);
      }
      // 无论成功、取消还是失败都解除标记，包括排队的重复请求命中 running 时不重复移除。
      if (guid != null) {
        connecting?.unmark(guid);
      }
    });
    return future;
  }

  /// 记录手动连接的候选地址，供后续配对消息确定持久化地址。
  void rememberPairingAddress(String address) => _pendingPairingAddresses.add(address);

  /// 处理已完成握手的客户端。
  /// 处理传输层断开。
  void onTransportClosed(SecureSocketClient client, {required String reason}) => handleTransportClosed(client, reason: reason);

  /// 转发 Socket 消息到会话处理器。
  Future<void> onSocketReceived(SecureSocketClient client, MessageData msg) => handleSocketMessage(client, msg);

  /// 关闭全部中转会话。
  Future<void> closeForwardSessions() async {
    for (final session in sessions.snapshot().where((item) => item.socket.isForwardMode)) {
      await closeSession(
        session.dev.guid,
        session.socket,
        reason: 'forward disconnected',
        autoReconnect: false,
      );
    }
  }

  /// 请求设备同步缺失数据
  Future<void> requestMissingData([String? devId]) async {
    final clipboardSource = await ref.read(clipboardSourceProvider.future);
    if (devId != null) {
      final devSkt = sessions.get(devId);
      if (devSkt == null) return;
      final allAppInfos = clipboardSource.appInfos;
      final ownedAppIds = allAppInfos.where((item) => item.devId == devId).map((item) => item.appId).toList();
      await sendData(devSkt.dev, .reqMissingData, {
        'appIds': ownedAppIds,
      });
    } else {
      if (!_syncSettings.autoSyncMissingData) {
        return;
      }
      final devs = sessions.snapshot().where((dev) => dev.isPaired).map(((item) => item.dev)).toList();
      final allAppInfos = clipboardSource.appInfos;
      for (var dev in devs) {
        final ownedAppIds = allAppInfos.where((item) => item.devId == dev.guid).map((item) => item.appId).toList();
        await sendData(dev, .reqMissingData, {
          'appIds': ownedAppIds,
        });
      }
    }
  }

  /// 统一处理直连和中转收到的业务消息。
  Future<void> handleSocketMessage(SecureSocketClient client, MessageData msg) async {
    final dev = msg.send;
    logger.debug(tag, '${dev.name} ${msg.key}');
    final address = _pendingPairingAddresses.firstWhereOrNull((ip) => ip.split(':')[0] == client.ip);
    switch (msg.key) {
      case .disConnect:
        await closeSession(dev.guid, client, reason: 'remote disconnect', autoReconnect: false);
        break;
      case .forgetDev:
        await forgetDevice(dev);
        break;
      case .ackSync:
      case .sync:
        _onSyncMsg(ref, msg, .direct);
        break;
      case .missingData:
        _onMissingData(ref, msg);
        break;
      case .reqMissingData:
        await _onRequestMissingData(ref, msg);
        break;
      case .reqAppInfo:
        await _onRequestAppInfo(this, ref, msg);
        break;
      case .appInfo:
        await _onReceiveAppInfo(this, ref, msg);
        break;
      case .reqPairing:
        await _requestPairingDevice(this, msg);
        break;
      case .pairing:
        await _onDevicePairing(this, msg, address);
        break;
      case .paired:
        await _onDevicePaired(this, msg, address);
        break;
      case .cancelPairing:
        _onDevicePairingCanceled(this, msg);
        break;
      case .file:
        await _onReceiveFile(ref, client, msg);
        break;
      default:
    }
  }

  /// 串行处理一个连接候选，避免旧会话和新候选同时登记。
  Future<bool> processCandidate(DeviceConnectionRequest request) async {
    SecureSocketClient? candidate;
    try {
      if (request.token.isCanceled) return false;
      final expectedDevId = request.expectedDevId;
      if (expectedDevId != null) {
        final online = await _probeCurrentSessionBeforeCandidate(expectedDevId, request.token, reason: 'probe before ${request.description}');
        if (online || request.token.isCanceled) return online;
      }
      candidate = await request.connect(request.token);
      if (request.token.isCanceled) {
        await candidate.close();
        return false;
      }
      return registerCandidate(candidate, expectedDevId: expectedDevId, token: request.token);
    } catch (error, stackTrace) {
      if (error is DeviceConnectException) {
        logger.debug(
          DeviceConnectionQueue.tag,
          'request=${request.description}, error=${error.message}',
        );
      } else {
        logger.debug(tag, 'Device connection candidate failed. key=${request.workerKey}, request=${request.description}, error=$error $stackTrace');
      }
      await candidate?.close();
      return false;
    }
  }

  /// 探活现有会话，在线时保留旧连接。
  Future<bool> _probeCurrentSessionBeforeCandidate(String devId, CancelToken token, {required String reason}) async {
    final current = sessions.get(devId);
    if (current == null) return false;
    if (await current.socket.testOnline()) {
      logger.debug(tag, 'Skip new connection because current session is online. device=$devId');
      return true;
    }
    if (token.isCanceled) return false;
    await closeSession(devId, current.socket, reason: reason, autoReconnect: false);
    return false;
  }

  /// 登记握手完成的客户端，并替换已经失效的旧会话。
  Future<bool> registerCandidate(SecureSocketClient client, {String? expectedDevId, CancelToken? token}) async {
    if (token?.isCanceled ?? false) {
      await client.close();
      return false;
    }
    final dev = client.devInfo;
    if (dev.guid == _self.guid || (expectedDevId != null && expectedDevId != dev.guid)) {
      await client.close();
      return false;
    }
    while (true) {
      final current = sessions.get(dev.guid);
      if (current == null || identical(current.socket, client)) break;
      if (await current.socket.testOnline()) {
        _reconnectNotifier.cancelReconnect(dev.guid);
        await client.close();
        return true;
      }
      await closeSession(dev.guid, current.socket, reason: 'replace stale session with ready candidate', autoReconnect: false);
      if (token?.isCanceled ?? false) {
        await client.close();
        return false;
      }
    }
    sessions.put(
      DeviceSocketSession(
        dev: dev,
        socket: client,
        isPaired: client.isPaired,
        minVersion: client.minVersion,
        version: client.version,
      ),
    );
    // 如果保存了但是实际结果是未配对状态则本地忘记设备
    if (!client.isPaired && _deviceState.hasStored(dev.guid)) {
      await forgetDevice(dev);
    }
    _reconnectNotifier.cancelReconnect(dev.guid);
    await onDeviceConnected(dev, client, client.minVersion, client.version);
    if (client.isPaired) {
      unawaited(requestMissingData());
      try {
        unawaited(_rulesExecutor.requestAppInfo(dev.guid));
      } catch (error, stackTrace) {
        logger.debug(tag, 'Request app info after Socket connected failed: $error $stackTrace');
      }
    }
    return true;
  }

  /// 关闭当前会话并按需触发重连。
  Future<void> closeSession(String devId, SecureSocketClient client, {required String reason, bool autoReconnect = true, bool sendDisconnect = false, bool manual = false}) async {
    final session = sessions.removeIfCurrent(devId, client);
    if (session == null) return;
    session.closing = true;
    _reconnectNotifier.cancelReconnect(devId);
    _deviceNotifier.clearPairingSource(devId, session.socket.isForwardMode ? .server : .direct, force: true);
    _deviceState.registry.removeDevice(devId);
    final isPaired = session.isPaired;
    final shouldNotify = isPaired && autoReconnect && !_disposed;
    _deviceNotifier.emitLifecycleEvent(DeviceDisconnected(devId, manual: manual, notify: shouldNotify));
    if (sendDisconnect) {
      try {
        await client.send(
          MessageData(
            send: _localDeviceInfo.baseDeviceInfo,
            key: .disConnect,
            data: const <String, dynamic>{},
          ).toJson(),
        );
      } catch (error, stackTrace) {
        logger.debug(tag, 'Send disconnect before close failed. device=$devId, error=$error $stackTrace');
      }
    }
    await client.close();
    if (shouldNotify && !_disposed) {
      unawaited(_reconnectNotifier.attemptReconnect(devId));
    }
    logger.debug(tag, 'Device Socket closed. device=$devId, reason=$reason');
  }

  /// 底层传输关闭时移除对应会话。
  void handleTransportClosed(SecureSocketClient client, {required String reason}) {
    final entry = sessions.findBySocket(client);
    if (entry != null) {
      unawaited(closeSession(entry.key, client, reason: reason));
    }
  }

  /// 完成配对状态写入并发布设备生命周期事件。
  Future<void> onDevicePaired(BaseDeviceInfo dev, bool result, String? address) async {
    logger.debug(tag, '${dev.name} paired，address：$address');
    sessions.get(dev.guid)?.isPaired = result;
    if (result) {
      final protocol = (address?.isInternalIPv4 ?? false) ? TransportProtocol.direct : TransportProtocol.server;
      final dbDev = await _deviceDao.getById(dev.guid);
      await _deviceNotifier.confirmPairingState(
        device:
            dbDev ??
            Device(
              guid: dev.guid,
              devName: dev.name,
              uid: 0,
              type: dev.type.value,
              internalAddress: (address?.isInternalIPv4 ?? false) ? address : null,
              address: address,
              isPaired: true,
            ),
        localIsPaired: true,
        remoteIsPaired: true,
        protocol: protocol,
        manual: true,
      );
    }
    _deviceNotifier.emitLifecycleEvent(
      DevicePaired(
        device: dev,
        result: result,
        address: address,
      ),
    );
  }

  /// 清理取消配对状态和系统通知。
  Future<void> onPairingCanceled(BaseDeviceInfo dev) async {
    logger.debug(tag, '${dev.name} cancelPairing');
    await _closePairingRequest(dev.guid);
    _deviceNotifier.emitLifecycleEvent(DevicePairingCanceled(dev));
  }

  /// 忘记设备并同步本地配对状态(仅修改本地)。
  Future<void> forgetDevice(BaseDeviceInfo dev, {bool updatePairingState = true}) async {
    logger.debug(tag, '${dev.name} forget');
    // 取消该设备正在进行的重连，避免取消配对后仍持续重连
    _reconnectNotifier.cancelReconnect(dev.guid);
    sessions.get(dev.guid)?.isPaired = false;
    final session = sessions.get(dev.guid);
    if (updatePairingState) {
      final dbDev = await _deviceDao.getById(dev.guid);
      await _deviceNotifier.confirmPairingState(
        device:
            dbDev ??
            Device(
              guid: dev.guid,
              devName: dev.name,
              uid: 0,
              type: dev.type.value,
              isPaired: false,
            ),
        localIsPaired: false,
        remoteIsPaired: false,
        protocol: session?.socket.isForwardMode ?? false ? .server : .direct,
        manual: true,
      );
    }
    _deviceNotifier.emitLifecycleEvent(DeviceForgotten(dev));
  }

  /// 关闭并清理指定设备的配对请求资源。
  ///
  /// 弹窗、通知、超时定时器三者统一在此一起撤销
  Future<bool> _closePairingRequest(String devId) async {
    final request = _pairingRequests.remove(devId);
    if (request == null) {
      return false;
    }
    _revokePairingNotify(request);
    request.dialogTimeoutTimer?.cancel();
    request.dialogTimeoutTimer = null;
    return request.dialogCtl.close();
  }

  /// 撤销配对码系统通知并把请求态中的通知 id 置空。
  ///
  /// 撤销动作配合关闭弹窗一起进行（即通过 [_closePairingRequest]），
  void _revokePairingNotify(_PairingRequestState request) {
    final notifyId = request.notifyId;
    if (notifyId == null) {
      return;
    }
    request.notifyId = null;
    _notifyNotifier.cancel('dev-pairing-${request.devId}', notifyId);
  }

  /// 取消该设备的配对：清理本机请求态（如有）并告知对端。
  ///
  /// 双角色语义：
  /// - 被请求方调用（本机存在请求态）：清理验证码、弹窗、通知，再向对端发送取消；
  /// - 请求方调用（本机无请求态，等待输入阶段）：仅向对端发送取消消息。
  /// 取消消息发送失败（会话已断）仅记录日志，对端由自身的弹窗超时兜底回收。
  Future<void> cancelPairing(BaseDeviceInfo dev) async {
    final hasRequest = _pairingRequests.containsKey(dev.guid);
    if (hasRequest) {
      _deviceParingCodeNotifier.removeCode(dev.guid);
      await _closePairingRequest(dev.guid);
    }
    try {
      await sendData(dev, .cancelPairing, {}, false);
    } catch (err) {
      logger.debug(tag, 'send cancelPairing failed. device=${dev.name}, error=$err');
    }
  }

  /// 记录连接成功后的地址、在线状态和设备生命周期事件。
  /// 地址落库包含异步写库，期间连接可能已被关闭并走完 [closeSession] 清理；
  /// 此时会话已不是当前连接，不能再登记在线状态，否则注册表/发现列表与会话表永久漂移。
  Future<void> onDeviceConnected(BaseDeviceInfo dev, SecureSocketClient client, AppVersion minVersion, AppVersion version) async {
    final port = client.isForwardMode ? _forwardServer.forwardServerPort : client.port;
    final address = '${client.ip}:$port';
    if (address.isInternalIPv4) {
      await _deviceDao.updateDeviceInternalAddress(dev.guid, address);
    }
    await _deviceDao.updateDeviceAddress(dev.guid, address);
    if (!sessions.isCurrent(dev.guid, client)) {
      logger.debug(tag, 'Skip device registration because session is gone. device=${dev.guid}');
      return;
    }
    _deviceState.registry.addDevice(dev, client.isForwardMode ? .server : .direct, version, minVersion);
    _deviceNotifier.emitLifecycleEvent(
      DeviceConnected(
        device: dev,
        minVersion: minVersion,
        version: version,
        protocol: client.isForwardMode ? .server : .direct,
      ),
    );
  }

  /// 向当前会话发送消息；发送失败时交给直连层关闭底层传输。
  /// 会话已被移除或尚未登记时抛出 [DeviceNotConnectedException]。
  @override
  Future<void> sendData(BaseDeviceInfo device, MsgType key, Map<String, dynamic> data, [bool onlyPaired = true]) async {
    final self = _localDeviceInfo.baseDeviceInfo;
    final session = sessions.get(device.guid);
    if (session == null) {
      throw DeviceNotConnectedException(device.guid);
    }
    if (session.version < minVersion) {
      logger.warn(tag, 'skip send because device version is incompatible. devId=${device.guid}, msgType=${key.name}');
      return;
    }
    if (onlyPaired && !session.isPaired) {
      logger.warn(tag, 'skip send because device is not paired. devId=${device.guid}, msgType=${key.name}');
      return;
    }
    final msg = MessageData(
      send: self,
      key: key,
      data: data,
      recv: null,
    );
    await session.socket.send(msg.toJson());
  }
}

/// 单个设备的配对请求运行态：本机展示的弹窗控制器与携带验证码的通知 id。
class _PairingRequestState {
  /// 发起配对请求的设备 id，用于撤销通知时拼接 key。
  final String devId;

  /// 本机展示配对请求弹窗的控制器。
  final DialogController dialogCtl;

  /// 撤销验证码系统通知所需的 id，可能为空（通知失败时）。
  int? notifyId;

  /// 配对码有效期定时器，到点关闭弹窗并撤销通知。
  Timer? dialogTimeoutTimer;

  _PairingRequestState({
    required this.devId,
    required this.dialogCtl,
    this.notifyId,
  });
}

/// 维护正在建立连接的设备 id 集合
@Riverpod(keepAlive: true)
class DeviceConnectingNotifier extends _$DeviceConnectingNotifier {
  @override
  Set<String> build() {
    return const <String>{};
  }

  /// 标记设备为连接中
  void mark(String guid) {
    if (state.contains(guid)) {
      return;
    }
    state = {...state, guid};
  }

  /// 解除设备的连接中标记
  void unmark(String guid) {
    if (!state.contains(guid)) {
      return;
    }
    state = state.where((item) => item != guid).toSet();
  }
}
