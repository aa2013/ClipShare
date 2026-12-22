import 'package:clipshare/core/database/tables/device.dart';
import 'package:clipshare/core/services/device/device_provider.dart';
import 'package:clipshare/core/services/device/device_registry.dart';
import 'package:clipshare/core/services/device/local_device_info.dart';
import 'package:clipshare/core/services/transport/file/file_transfer_provider.dart';
import 'package:clipshare/core/services/transport/file/models/file_transfer_task.dart';
import 'package:clipshare/features/file_transfer/providers/send_compose_provider.dart';
import 'package:clipshare/shared/models/app/version.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

/// 固定在线且已配对设备的设备源替身，按传入设备注册直连协议。
class _FakeDeviceNotifier extends DeviceNotifier {
  _FakeDeviceNotifier(this.devices);

  final List<Device> devices;

  @override
  Future<DeviceState> build() async {
    final registry = DeviceRegistry();
    for (final dev in devices) {
      registry.addDevice(
        BaseDeviceInfo.fromDevice(dev),
        .direct,
        const AppVersion('1.0.0', '1'),
        const AppVersion('1.0.0', '1'),
      );
    }
    return DeviceState(
      storedDevices: {for (final dev in devices) dev.guid: dev},
      discoveryDevices: const {},
      registry: registry,
      self: const Device(guid: 'self', devName: 'Self', uid: 0, type: 'Windows', isPaired: true),
      selfId: 'self',
    );
  }
}

/// 只承载空队列的传输中枢替身。
class _FakeFileTransferNotifier extends FileTransferNotifier {
  @override
  List<FileTransferTask> build() => const [];
}

/// 构造已配对设备。
Device _device(String guid, String name) {
  return Device(guid: guid, devName: name, uid: 0, type: 'Android', isPaired: true);
}

void main() {
  test('每次进入发送面板按唯一在线设备重置选中', () async {
    final container = ProviderContainer(
      overrides: [
        deviceProvider.overrideWith(() => _FakeDeviceNotifier([_device('a', 'Laptop')])),
        fileTransferProvider.overrideWith(_FakeFileTransferNotifier.new),
      ],
    );
    addTearDown(container.dispose);
    await container.read(deviceProvider.future);
    final compose = container.read(sendComposeProvider.notifier);

    compose.openOverlay();
    expect(container.read(sendComposeProvider).selectedDevIds, {'a'});

    compose.closeOverlay();
    compose.clearDevices();
    compose.openOverlay();
    expect(container.read(sendComposeProvider).selectedDevIds, {'a'});
  });
}
