import 'dart:io';

import 'package:clipshare/core/database/app_database.dart';
import 'package:clipshare/core/database/app_database_provider.dart';
import 'package:clipshare/core/database/tables/device.dart';
import 'package:clipshare/core/services/device/device_provider.dart';
import 'package:clipshare/core/services/device/device_registry.dart';
import 'package:clipshare/core/services/device/events/device_lifecycle_event.dart';
import 'package:clipshare/core/services/device/local_device_info.dart';
import 'package:clipshare/core/services/device/local_device_info_provider.dart';
import 'package:clipshare/core/services/transport/client/socket/secure_socket_client.dart';
import 'package:clipshare/core/services/transport/heartbeat/transport_heartbeat_provider.dart';
import 'package:clipshare/core/services/transport/models/local_socket_base_info.dart';
import 'package:clipshare/core/services/transport/models/socket_crypto_config.dart';
import 'package:clipshare/core/services/transport/socket/session/device_socket_session_store.dart';
import 'package:clipshare/core/services/transport/socket/session/session_provider.dart';
import 'package:clipshare/shared/enums/transport_protocol.dart';
import 'package:clipshare/shared/extensions/platform_extension.dart';
import 'package:clipshare/shared/models/app/version.dart';
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

/// 复用性能友好的固定素数，避免测试中生成大素数的开销。
final _testPrime = (BigInt.one << 255) - BigInt.from(19);
final _testPrivateKey = BigInt.parse('1234567890123456789012345678901234567890');

LocalSocketBaseInfo _baseInfo(String guid) {
  return LocalSocketBaseInfo(
    cryptoConfig: SocketCryptoConfig(prime1: _testPrime, prime2: _testPrivateKey),
    baseDeviceInfo: BaseDeviceInfo(guid: guid, name: guid, type: PlatformType.windows),
    localListenPort: 0,
    localVersion: const AppVersion('1.0.0', '100'),
    minVersion: const AppVersion('1.0.0', '100'),
  );
}

/// 隔离心跳依赖：本测试只验证连接登记，不需要真实定时器与屏幕事件。
class _FakeTransportHeartbeat extends TransportHeartbeatNotifier {
  @override
  void build() {}

  @override
  void registerTask(TransportHeartbeatTask task) {}

  @override
  void unregisterTask(String name) {}

  @override
  void start(String name, {bool immediately = true}) {}

  @override
  void stop(String name, {TransportHeartbeatStopReason reason = TransportHeartbeatStopReason.manual}) {}
}

class _FakeDeviceNotifier extends DeviceNotifier {
  final DeviceState _state;

  _FakeDeviceNotifier(this._state);

  @override
  Future<DeviceState> build() async => _state;
}

void main() {
  late AppDatabase db;
  late DeviceRegistry registry;
  late ProviderContainer container;
  late ServerSocket server;
  late Socket peer;
  late SecureSocketClient client;

  const version = AppVersion('1.0.0', '100');
  final dev = BaseDeviceInfo(guid: 'dev-race', name: 'dev-race', type: PlatformType.windows);

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    registry = DeviceRegistry();
    container = ProviderContainer(
      overrides: [
        appDbProvider.overrideWith((ref) async => db),
        localDeviceInfoProvider.overrideWith(
          (ref) async => LocalDeviceInfo(
            baseDeviceInfo: BaseDeviceInfo(guid: 'self', name: 'self', type: PlatformType.windows),
            appVersion: version,
            androidOsVersion: 0,
            localName: 'self',
            self: unknownDevice(),
          ),
        ),
        deviceProvider.overrideWith(
          () => _FakeDeviceNotifier(
            DeviceState(
              storedDevices: const {},
              discoveryDevices: const {},
              registry: registry,
              self: unknownDevice(),
              selfId: 'self',
            ),
          ),
        ),
        transportHeartbeatProvider.overrideWith(_FakeTransportHeartbeat.new),
      ],
    );
    await container.read(deviceProvider.future);
    await container.read(localDeviceInfoProvider.future);
    await container.read(appDbProvider.future);

    server = await ServerSocket.bind(InternetAddress.loopbackIPv4, 0);
    peer = await Socket.connect(InternetAddress.loopbackIPv4, server.port);
    final accepted = await server.first;
    client = SecureSocketClient.fromSocket(
      socket: accepted,
      serverPort: 45678,
      localBaseInfo: _baseInfo('self'),
      allowUnpairedConnection: () => true,
      loadDevice: (_) => null,
      onMessage: (_, __) {},
      onDone: (_) {},
      onError: (_, __) {},
    );
    // 会话未完成握手，关闭时 ready future 会以异常收尾，这里显式忽略避免未捕获错误。
    client.waitReady().ignore();
  });

  tearDown(() async {
    container.dispose();
    await client.close();
    await peer.close();
    await server.close();
    await db.close();
  });

  /// 登记时会话仍是当前连接时，必须写入注册表并发布 DeviceConnected。
  test('会话有效时登记在线状态', () async {
    final notifier = container.read(sessionProvider.notifier);
    notifier.sessions.put(
      DeviceSocketSession(
        dev: dev,
        socket: client,
        isPaired: false,
        minVersion: version,
        version: version,
      ),
    );
    final events = <DeviceLifecycleEvent>[];
    container.read(deviceProvider.notifier).lifecycleEvents.listen(events.add);

    await notifier.onDeviceConnected(dev, client, version, version);
    await pumpEventQueue();

    expect(registry.getProtocol(dev.guid), TransportProtocol.direct);
    expect(events.whereType<DeviceConnected>(), hasLength(1));
  });

  /// 登记过程中连接已断开并完成会话清理时，不能再把设备登记为在线。
  test('会话在登记期间消失时不登记在线状态', () async {
    final notifier = container.read(sessionProvider.notifier);
    notifier.sessions.put(
      DeviceSocketSession(
        dev: dev,
        socket: client,
        isPaired: false,
        minVersion: version,
        version: version,
      ),
    );
    // 模拟写库期间 closeSession 已移除会话
    notifier.sessions.removeIfCurrent(dev.guid, client);
    final events = <DeviceLifecycleEvent>[];
    container.read(deviceProvider.notifier).lifecycleEvents.listen(events.add);

    await notifier.onDeviceConnected(dev, client, version, version);
    await pumpEventQueue();

    expect(registry.getProtocol(dev.guid), isNull);
    expect(events, isEmpty);
  });
}
