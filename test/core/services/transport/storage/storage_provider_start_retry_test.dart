import 'dart:io';

import 'package:clipshare/core/database/tables/device.dart';
import 'package:clipshare/core/platform/channels/android/android_channel_provider.dart';
import 'package:clipshare/core/services/device/device_provider.dart';
import 'package:clipshare/core/services/device/device_registry.dart';
import 'package:clipshare/core/services/device/local_device_info.dart';
import 'package:clipshare/core/services/device/local_device_info_provider.dart';
import 'package:clipshare/core/services/transport/heartbeat/transport_heartbeat_provider.dart';
import 'package:clipshare/core/services/transport/storage/storage_provider.dart';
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

void main() {
  test('启动创建基础目录失败后复位启动标记并允许再次启动', () async {
    // 测试绑定默认拦截所有 HTTP 请求，这里放行本机 WebDAV 模拟服务端。
    final previousOverrides = HttpOverrides.current;
    HttpOverrides.global = null;
    addTearDown(() => HttpOverrides.global = previousOverrides);

    var mkcolCount = 0;
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    server.listen((request) async {
      try {
        await request.drain<void>();
        if (request.method == 'MKCOL') {
          mkcolCount++;
        }
        request.response.statusCode = HttpStatus.internalServerError;
        await request.response.close();
      } catch (_) {
        // 测试结束时关闭服务可能中断连接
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
        displayName: 'test-storage-retry',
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

    final storage = container.read(storageProvider.notifier);

    await storage.start();
    final firstCount = mkcolCount;
    expect(firstCount, greaterThan(0));

    await storage.start();
    expect(mkcolCount, greaterThan(firstCount));
  });
}
