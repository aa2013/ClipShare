import 'package:clipshare/core/database/tables/device.dart';
import 'package:clipshare/core/runtime/app_state/app_state.dart';
import 'package:clipshare/core/runtime/app_state/app_state_provider.dart';
import 'package:clipshare/core/services/device/device_provider.dart';
import 'package:clipshare/core/services/device/device_registry.dart';
import 'package:clipshare/core/services/device/local_device_info.dart';
import 'package:clipshare/core/services/device/local_device_info_provider.dart';
import 'package:clipshare/core/services/transport/socket/forward/forward_server_provider.dart';
import 'package:clipshare/core/services/transport/socket/session/reconnect_provider.dart';
import 'package:clipshare/core/services/transport/socket/session/session_provider.dart';
import 'package:clipshare/shared/extensions/platform_extension.dart';
import 'package:clipshare/shared/models/app/version.dart';
import 'package:clipshare/shared/utils/parallerl_task.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

/// 固定在线网络状态，避免读取系统网络流。
class _FakeAppStateNotifier extends AppStateNotifier {
  @override
  AppState build() {
    return const AppState(currentNetworkType: ConnectivityResult.wifi);
  }
}

/// 提供目标设备存储信息且不注册协议的设备状态替身。
class _TestDeviceNotifier extends DeviceNotifier {
  final Device device;

  _TestDeviceNotifier(this.device);

  @override
  Future<DeviceState> build() async {
    return DeviceState(
      storedDevices: {device.guid: device},
      discoveryDevices: const {},
      registry: DeviceRegistry(),
      self: device,
      selfId: device.guid,
    );
  }
}

/// 记录在线探测结果，不建立真实会话。
class _TestSessionNotifier extends SessionNotifier {
  @override
  void build() {}

  @override
  Future<bool> testIsOnline(String devId, {bool autoReconnect = true}) async => false;
}

/// 记录中转连接尝试并可控连接状态。
class _RecordingForwardServer extends ForwardServerNotifier {
  bool isConnected = true;
  final connectCalls = <String>[];

  @override
  bool build() => false;

  @override
  bool get connected => isConnected;

  @override
  Future<bool> connectDevice(String devId, {CancelToken? cancelToken}) async {
    connectCalls.add(devId);
    return false;
  }
}

void main() {
  test('重连错峰时长按设备对确定性计算且不超过最大错峰', () {
    final a = calcForwardReconnectSkew(localDevId: 'guid', targetDevId: 'dev-1');
    final b = calcForwardReconnectSkew(localDevId: 'guid', targetDevId: 'dev-1');
    expect(a, b);
    expect(a.inMilliseconds, inInclusiveRange(0, 1200));
  });

  test('直连转中转前等待错峰延迟，取消重连后不再发起中转连接', () async {
    const targetGuid = 'dev-1';
    // 选一个错峰延迟适中的本机 id，便于确定性地在延迟期间取消
    late String localGuid;
    late Duration skew;
    for (var i = 0; i < 2000; i++) {
      final candidate = 'self-$i';
      final value = calcForwardReconnectSkew(localDevId: candidate, targetDevId: targetGuid);
      if (value.inMilliseconds >= 40 && value.inMilliseconds <= 150) {
        localGuid = candidate;
        skew = value;
        break;
      }
    }
    final device = Device(
      guid: targetGuid,
      devName: 'Remote',
      uid: 0,
      type: 'Windows',
      isPaired: true,
    );
    final forward = _RecordingForwardServer();
    final session = _TestSessionNotifier();
    final localDevice = LocalDeviceInfo(
      baseDeviceInfo: BaseDeviceInfo(guid: localGuid, name: 'self', type: PlatformType.windows),
      appVersion: const AppVersion('1.0.0', '100'),
      androidOsVersion: 0,
      localName: 'self',
      self: device.copyWith(guid: localGuid),
    );
    final container = ProviderContainer(
      overrides: [
        appStateProvider.overrideWith(_FakeAppStateNotifier.new),
        deviceProvider.overrideWith(() => _TestDeviceNotifier(device)),
        localDeviceInfoProvider.overrideWith((ref) async => localDevice),
        sessionProvider.overrideWith(() => session),
        forwardServerProvider.overrideWith(() => forward),
      ],
    );
    addTearDown(container.dispose);
    await container.read(deviceProvider.future);
    await container.read(localDeviceInfoProvider.future);
    container.read(appStateProvider);
    final notifier = container.read(reconnectProvider.notifier);

    final task = notifier.attemptReconnect(targetGuid, true);
    await Future<void>.delayed(const Duration(milliseconds: 10));
    notifier.cancelReconnect(targetGuid);
    await task;
    expect(forward.connectCalls, isEmpty);

    // 未取消时延迟结束后发起一次中转连接
    await notifier.attemptReconnect(targetGuid, true);
    expect(forward.connectCalls, [targetGuid]);
    expect(skew.inMilliseconds, greaterThan(0));
  });

  test('错峰等待期间中转连接断开时不再发起中转连接', () async {
    const targetGuid = 'dev-1';
    late String localGuid;
    for (var i = 0; i < 2000; i++) {
      final candidate = 'self-$i';
      final value = calcForwardReconnectSkew(localDevId: candidate, targetDevId: targetGuid);
      if (value.inMilliseconds >= 40 && value.inMilliseconds <= 150) {
        localGuid = candidate;
        break;
      }
    }
    final device = Device(
      guid: targetGuid,
      devName: 'Remote',
      uid: 0,
      type: 'Windows',
      isPaired: true,
    );
    final forward = _RecordingForwardServer();
    final session = _TestSessionNotifier();
    final localDevice = LocalDeviceInfo(
      baseDeviceInfo: BaseDeviceInfo(guid: localGuid, name: 'self', type: PlatformType.windows),
      appVersion: const AppVersion('1.0.0', '100'),
      androidOsVersion: 0,
      localName: 'self',
      self: device.copyWith(guid: localGuid),
    );
    final container = ProviderContainer(
      overrides: [
        appStateProvider.overrideWith(_FakeAppStateNotifier.new),
        deviceProvider.overrideWith(() => _TestDeviceNotifier(device)),
        localDeviceInfoProvider.overrideWith((ref) async => localDevice),
        sessionProvider.overrideWith(() => session),
        forwardServerProvider.overrideWith(() => forward),
      ],
    );
    addTearDown(container.dispose);
    await container.read(deviceProvider.future);
    await container.read(localDeviceInfoProvider.future);
    container.read(appStateProvider);
    final notifier = container.read(reconnectProvider.notifier);

    final task = notifier.attemptReconnect(targetGuid, true);
    await Future<void>.delayed(const Duration(milliseconds: 10));
    forward.isConnected = false;
    await task;
    expect(forward.connectCalls, isEmpty);
  });
}
