import 'package:clipshare/core/database/tables/device.dart';
import 'package:clipshare/core/services/device/device_provider.dart';
import 'package:clipshare/core/services/device/device_registry.dart';
import 'package:clipshare/core/services/device/local_device_info.dart';
import 'package:clipshare/core/services/device/local_device_info_provider.dart';
import 'package:clipshare/core/services/transport/client/socket/secure_socket_client.dart';
import 'package:clipshare/core/services/transport/enums/msg_type.dart';
import 'package:clipshare/core/services/transport/message_sender/message_sender_provider.dart';
import 'package:clipshare/core/services/transport/socket/session/device_socket_session_store.dart';
import 'package:clipshare/core/services/transport/socket/session/session_provider.dart';
import 'package:clipshare/core/settings/forward/forward_settings.dart';
import 'package:clipshare/core/settings/forward/forward_settings_provider.dart';
import 'package:clipshare/shared/constants/version_constants.dart';
import 'package:clipshare/shared/extensions/platform_extension.dart';
import 'package:clipshare/shared/models/app/version.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

/// 提供在线设备与握手版本信息的设备状态替身。
class _FakeDeviceNotifier extends DeviceNotifier {
  final DeviceState _deviceState;

  _FakeDeviceNotifier(this._deviceState);

  @override
  Future<DeviceState> build() async => _deviceState;
}

/// 记录业务消息发送入参的会话服务替身。
class _RecordingSession extends SessionNotifier {
  final sent = <(String, MsgType)>[];

  @override
  void build() {}

  @override
  Future<void> sendData(
    BaseDeviceInfo device,
    MsgType key,
    Map<String, dynamic> data, [
    bool onlyPaired = true,
  ]) async {
    sent.add((device.guid, key));
  }
}

/// 仅实现发送入口的 Socket 客户端替身。
class _FakeSocketClient implements SecureSocketClient {
  final sent = <Map>[];

  @override
  Future<void> send(Map map) async {
    sent.add(map);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

Device _device(String guid) {
  return Device(guid: guid, devName: guid, uid: 0, type: 'Windows', isPaired: true);
}

void main() {
  test('广播与点对点发送跳过版本低于本机最低兼容版本的在线设备', () async {
    final registry = DeviceRegistry();
    final compatible = _device('compat');
    final old = _device('old');
    registry.addDevice(
      BaseDeviceInfo.fromDevice(compatible),
      .direct,
      const AppVersion('2.0.0', '100'),
      const AppVersion('1.0.0', '1'),
    );
    registry.addDevice(
      BaseDeviceInfo.fromDevice(old),
      .direct,
      const AppVersion('1.0.0', '20'),
      const AppVersion('1.0.0', '1'),
    );
    final session = _RecordingSession();
    final container = ProviderContainer(
      overrides: [
        deviceProvider.overrideWith(
          () => _FakeDeviceNotifier(
            DeviceState(
              storedDevices: {'compat': compatible, 'old': old},
              discoveryDevices: const {},
              registry: registry,
              self: _device('self'),
              selfId: 'self',
            ),
          ),
        ),
        forwardSettingsProvider.overrideWith((ref) async => const ForwardSettings()),
        sessionProvider.overrideWith(() => session),
      ],
    );
    addTearDown(container.dispose);
    await container.read(deviceProvider.future);
    await container.read(forwardSettingsProvider.future);
    final sender = container.read(messageSenderProvider.notifier);

    await sender.sendToAll(MsgType.ping, {});
    expect(session.sent.map((item) => item.$1), ['compat']);

    session.sent.clear();
    await sender.sendToDevice('old', MsgType.ping, {});
    expect(session.sent, isEmpty);
    await sender.sendToDevice('compat', MsgType.ping, {});
    expect(session.sent.map((item) => item.$1), ['compat']);
  });

  test('会话发送拦截版本低于本机最低兼容版本的设备', () async {
    final compatDev = BaseDeviceInfo(guid: 'compat', name: 'compat', type: PlatformType.windows);
    final oldDev = BaseDeviceInfo(guid: 'old', name: 'old', type: PlatformType.windows);
    final session = _TestSendSession();
    final container = ProviderContainer(
      overrides: [
        localDeviceInfoProvider.overrideWith(
          (ref) async => LocalDeviceInfo(
            baseDeviceInfo: BaseDeviceInfo(guid: 'self', name: 'self', type: PlatformType.windows),
            appVersion: const AppVersion('2.0.0', '100'),
            androidOsVersion: 0,
            localName: 'self',
            self: _device('self'),
          ),
        ),
        sessionProvider.overrideWith(() => session),
      ],
    );
    addTearDown(container.dispose);
    await container.read(localDeviceInfoProvider.future);
    final notifier = container.read(sessionProvider.notifier);

    final oldClient = _FakeSocketClient();
    notifier.sessions.put(
      DeviceSocketSession(
        dev: oldDev,
        socket: oldClient,
        isPaired: true,
        minVersion: const AppVersion('1.0.0', '1'),
        version: const AppVersion('1.0.0', '20'),
      ),
    );
    await notifier.sendData(oldDev, MsgType.ping, {});
    expect(oldClient.sent, isEmpty);

    final compatClient = _FakeSocketClient();
    notifier.sessions.put(
      DeviceSocketSession(
        dev: compatDev,
        socket: compatClient,
        isPaired: true,
        minVersion: const AppVersion('1.0.0', '1'),
        version: const AppVersion('2.0.0', '100'),
      ),
    );
    await notifier.sendData(compatDev, MsgType.ping, {});
    expect(compatClient.sent, hasLength(1));
  });

  test('模块最低对端版本不满足时不发送，满足时正常发送', () async {
    final registry = DeviceRegistry();
    final oldDev = _device('peerOld');
    final newDev = _device('peerNew');
    registry.addDevice(
      BaseDeviceInfo.fromDevice(oldDev),
      .direct,
      const AppVersion('2.0.0', '31'),
      const AppVersion('1.0.0', '1'),
    );
    registry.addDevice(
      BaseDeviceInfo.fromDevice(newDev),
      .direct,
      const AppVersion('2.0.0', '32'),
      const AppVersion('1.0.0', '1'),
    );
    final session = _RecordingSession();
    final container = ProviderContainer(
      overrides: [
        deviceProvider.overrideWith(
          () => _FakeDeviceNotifier(
            DeviceState(
              storedDevices: {'peerOld': oldDev, 'peerNew': newDev},
              discoveryDevices: const {},
              registry: registry,
              self: _device('self'),
              selfId: 'self',
            ),
          ),
        ),
        forwardSettingsProvider.overrideWith((ref) async => const ForwardSettings()),
        sessionProvider.overrideWith(() => session),
      ],
    );
    addTearDown(container.dispose);
    await container.read(deviceProvider.future);
    await container.read(forwardSettingsProvider.future);
    final sender = container.read(messageSenderProvider.notifier);

    await sender.sendToAll(MsgType.sync, {}, peerMinVersion: ocrSyncMinPeerVersion);
    expect(session.sent.map((item) => item.$1), ['peerNew']);

    session.sent.clear();
    await sender.sendToDevice('peerOld', MsgType.sync, {}, peerMinVersion: ocrSyncMinPeerVersion);
    expect(session.sent, isEmpty);
    await sender.sendToDevice('peerNew', MsgType.sync, {}, peerMinVersion: ocrSyncMinPeerVersion);
    expect(session.sent.map((item) => item.$1), ['peerNew']);
  });

  test('版本未知的设备按不支持模块要求处理', () async {
    final registry = DeviceRegistry();
    final unknownDev = _device('unknown');
    // 未登记版本的设备无法判断能力，模块要求版本时跳过
    registry.addDevice(
      BaseDeviceInfo.fromDevice(unknownDev),
      .direct,
      const AppVersion('0.0.0', '0'),
      const AppVersion('0.0.0', '0'),
    );
    registry.removeDevice('unknown');
    final session = _RecordingSession();
    final container = ProviderContainer(
      overrides: [
        deviceProvider.overrideWith(
          () => _FakeDeviceNotifier(
            DeviceState(
              storedDevices: {'unknown': unknownDev},
              discoveryDevices: const {},
              registry: registry,
              self: _device('self'),
              selfId: 'self',
            ),
          ),
        ),
        forwardSettingsProvider.overrideWith((ref) async => const ForwardSettings()),
        sessionProvider.overrideWith(() => session),
      ],
    );
    addTearDown(container.dispose);
    await container.read(deviceProvider.future);
    await container.read(forwardSettingsProvider.future);
    final sender = container.read(messageSenderProvider.notifier);

    await sender.sendToAll(MsgType.sync, {}, peerMinVersion: ocrSyncMinPeerVersion);
    expect(session.sent, isEmpty);
  });
}

/// 跳过真实会话初始化的发送测试替身。
class _TestSendSession extends SessionNotifier {
  @override
  void build() {}
}
