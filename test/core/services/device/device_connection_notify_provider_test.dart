import 'dart:async';

import 'package:clipshare/core/constants/app_constants.dart';
import 'package:clipshare/core/database/tables/device.dart';
import 'package:clipshare/core/services/device/device_connection_notify_provider.dart';
import 'package:clipshare/core/services/device/device_provider.dart';
import 'package:clipshare/core/services/device/device_registry.dart';
import 'package:clipshare/core/services/device/events/device_lifecycle_event.dart';
import 'package:clipshare/core/services/notify/notification_payload.dart';
import 'package:clipshare/core/services/notify/notify_provider.dart';
import 'package:clipshare/core/settings/notification/notification_settings.dart';
import 'package:clipshare/core/settings/notification/notification_settings_provider.dart';
import 'package:clipshare/core/settings/preference/preference_settings.dart';
import 'package:clipshare/core/settings/preference/preference_settings_provider.dart';
import 'package:fake_async/fake_async.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

const _devId = 'dev-notify';

/// 仅提供一条已配对设备记录，并接管生命周期事件广播，避免触达数据库与发现逻辑。
class _FakeDeviceNotifier extends DeviceNotifier {
  final Device _device;
  final _lifecycleEvents = StreamController<DeviceLifecycleEvent>.broadcast();

  _FakeDeviceNotifier(this._device);

  @override
  Future<DeviceState> build() async {
    ref.onDispose(() {
      _lifecycleEvents.close();
    });
    return DeviceState(
      storedDevices: {_device.guid: _device},
      discoveryDevices: const {},
      registry: DeviceRegistry(),
      self: unknownDevice(),
      selfId: 'self',
    );
  }

  @override
  Stream<DeviceLifecycleEvent> get lifecycleEvents => _lifecycleEvents.stream;

  @override
  void emitLifecycleEvent(DeviceLifecycleEvent event) {
    _lifecycleEvents.add(event);
  }
}

/// 记录系统通知内容，不调用平台插件，也不安排延时清理。
class _FakeNotifyNotifier extends NotifyNotifier {
  final List<String> contents = [];

  @override
  Future<void> build() async {}

  @override
  Future<int?> notify({
    required String content,
    required String key,
    String title = appName,
    Uri? notificationLogoUri,
    NotificationPayload? payload,
  }) async {
    contents.add(content);
    return null;
  }
}

/// 构造只关心断开通知开关的独立依赖容器。
ProviderContainer _createContainer({required bool notifyOnDevDisconn, required _FakeNotifyNotifier notify}) {
  final device = emptyDevice(guid: _devId, devName: 'TestDevice', isPaired: true);
  return ProviderContainer(
    overrides: [
      deviceProvider.overrideWith(() => _FakeDeviceNotifier(device)),
      notifyProvider.overrideWith(() => notify),
      notificationSettingsProvider.overrideWith((ref) async => NotificationSettings(notifyOnDevConn: false, notifyOnDevDisconn: notifyOnDevDisconn)),
      preferenceSettingsProvider.overrideWith((ref) async => const PreferenceSettings(useTrayFlashingForConnection: false)),
    ],
  );
}

/// 预热异步配置与设备状态并挂载通知服务，使其订阅生命周期事件流。
void _mount(ProviderContainer container, FakeAsync async) {
  container.read(deviceProvider.future).ignore();
  container.read(notificationSettingsProvider.future).ignore();
  container.read(preferenceSettingsProvider.future).ignore();
  async.flushMicrotasks();
  container.read(deviceConnectionNotifyProvider);
  async.flushMicrotasks();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('断开通知关闭时意外断开不发送系统通知', () {
    fakeAsync((async) {
      final notify = _FakeNotifyNotifier();
      final container = _createContainer(notifyOnDevDisconn: false, notify: notify);
      _mount(container, async);
      container.read(deviceProvider.notifier).emitLifecycleEvent(const DeviceDisconnected(_devId, notify: true));
      // 越过 1.5s 防抖窗口，确认定时器到点后也不发送
      async.elapse(const Duration(seconds: 2));
      expect(notify.contents, isEmpty);
      container.dispose();
    });
  });

  test('断开通知开启时意外断开发送一次系统通知', () {
    fakeAsync((async) {
      final notify = _FakeNotifyNotifier();
      final container = _createContainer(notifyOnDevDisconn: true, notify: notify);
      _mount(container, async);
      container.read(deviceProvider.notifier).emitLifecycleEvent(const DeviceDisconnected(_devId, notify: true));
      async.elapse(const Duration(seconds: 2));
      expect(notify.contents, hasLength(1));
      container.dispose();
    });
  });
}
