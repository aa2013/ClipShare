import 'dart:async';
import 'dart:io';

import 'package:clipshare/core/database/tables/device.dart';
import 'package:clipshare/core/platform/channels/android/android_channel_provider.dart';
import 'package:clipshare/core/services/device/device_provider.dart';
import 'package:clipshare/core/services/device/device_registry.dart';
import 'package:clipshare/core/services/device/local_device_info.dart';
import 'package:clipshare/core/services/device/local_device_info_provider.dart';
import 'package:clipshare/core/services/transport/events/forward_status_event_provider.dart';
import 'package:clipshare/core/services/transport/heartbeat/transport_heartbeat_provider.dart';
import 'package:clipshare/core/services/transport/storage/storage_provider.dart';
import 'package:clipshare/core/settings/forward/forward_server_status.dart';
import 'package:clipshare/core/settings/forward/forward_settings.dart';
import 'package:clipshare/core/settings/forward/forward_settings_provider.dart';
import 'package:clipshare/core/settings/forward/forward_way.dart';
import 'package:clipshare/shared/extensions/platform_extension.dart';
import 'package:clipshare/shared/models/app/version.dart';
import 'package:clipshare/shared/models/storage/web_dav_config.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

/// 隔离心跳副作用：初始化阶段不注册真实定时器。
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

/// 隔离设备发现事件流之外的设备依赖。
class _FakeDeviceNotifier extends DeviceNotifier {
  @override
  Future<DeviceState> build() async {
    return DeviceState(
      storedDevices: const {},
      discoveryDevices: const {},
      registry: DeviceRegistry(),
      self: unknownDevice(),
      selfId: 'self',
    );
  }
}

/// 隔离 Android 平台通道，避免初始化屏幕事件监听时访问原生实现。
class _FakeAndroidChannel extends AndroidChannelNotifier {
  @override
  void build() {}
}

/// 等待异步事件流完成派发。
Future<void> _flushEvents() => Future<void>.delayed(const Duration(milliseconds: 20));

void main() {
  test('stop during initialization resets forward status to disconnected', () async {
    // 测试绑定默认拦截所有 HTTP 请求，这里放行本机 WebDAV 模拟服务端。
    final previousOverrides = HttpOverrides.current;
    HttpOverrides.global = null;
    addTearDown(() => HttpOverrides.global = previousOverrides);

    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    final mkColStarted = Completer<void>();
    final releaseMkCol = Completer<void>();
    server.listen((request) async {
      try {
        await request.drain<void>();
        if (request.method == 'MKCOL') {
          if (!mkColStarted.isCompleted) {
            mkColStarted.complete();
            await releaseMkCol.future;
          }
          request.response.statusCode = HttpStatus.created;
        } else {
          request.response.statusCode = HttpStatus.ok;
        }
        await request.response.close();
      } catch (_) {
        // 停止流程可能中断连接
      }
    });
    addTearDown(() => server.close(force: true));

    final settings = ForwardSettings(
      enable: true,
      way: ForwardWay.webdav,
      webdavConfig: WebDAVConfig(
        server: 'http://127.0.0.1:${server.port}',
        username: 'user',
        password: 'pass',
        baseDir: '/clipshare',
        displayName: 'test-storage-stop',
      ),
    );
    final container = ProviderContainer(
      overrides: [
        forwardSettingsProvider.overrideWith((ref) async => settings),
        localDeviceInfoProvider.overrideWith(
          (ref) async => LocalDeviceInfo(
            baseDeviceInfo: BaseDeviceInfo(guid: 'self', name: 'self', type: PlatformType('Windows')),
            appVersion: const AppVersion('1.0.0', '100'),
            androidOsVersion: 0,
            localName: 'self',
            self: unknownDevice(),
          ),
        ),
        deviceProvider.overrideWith(_FakeDeviceNotifier.new),
        transportHeartbeatProvider.overrideWith(_FakeTransportHeartbeat.new),
        androidChannelProvider.overrideWith(_FakeAndroidChannel.new),
      ],
    );
    addTearDown(container.dispose);

    await container.read(forwardSettingsProvider.future);
    await container.read(localDeviceInfoProvider.future);
    await container.read(deviceProvider.future);

    final statuses = <ForwardServerStatus>[];
    final statusSubscription = container.read(forwardStatusEventProvider.notifier).forwardStatusEvents.listen(statuses.add);
    addTearDown(statusSubscription.cancel);

    final storage = container.read(storageProvider.notifier);
    final startFuture = storage.start();

    // 启动流程停在首个目录创建请求上，此时状态为初始化中。
    await mkColStarted.future;
    await _flushEvents();
    expect(statuses, [ForwardServerStatus.initializing]);

    await storage.stop();
    await _flushEvents();
    expect(statuses.last, ForwardServerStatus.disconnected);

    // 放行初始化的在途请求，已取消的启动流程不得再改写状态。
    releaseMkCol.complete();
    await startFuture;
    await _flushEvents();
    expect(statuses, [ForwardServerStatus.initializing, ForwardServerStatus.disconnected]);
  });
}
