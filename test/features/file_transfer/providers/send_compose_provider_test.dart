import 'package:clipshare/core/database/tables/device.dart';
import 'package:clipshare/core/services/device/device_provider.dart';
import 'package:clipshare/core/services/device/device_registry.dart';
import 'package:clipshare/core/services/device/local_device_info.dart';
import 'package:clipshare/core/services/device/local_device_info_provider.dart';
import 'package:clipshare/core/services/transport/file/file_transfer_provider.dart';
import 'package:clipshare/core/services/transport/file/models/file_transfer_task.dart';
import 'package:clipshare/core/services/transport/file/models/pending_transfer_file.dart';
import 'package:clipshare/features/file_transfer/providers/send_compose_provider.dart';
import 'package:clipshare/shared/extensions/platform_extension.dart';
import 'package:clipshare/shared/models/app/version.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

/// 固定在线且已配对设备的设备源替身，按传入设备注册直连协议。
class _FakeDeviceNotifier extends DeviceNotifier {
  _FakeDeviceNotifier(this.devices, {this.incompatibleGuids = const {}});

  final List<Device> devices;
  final Set<String> incompatibleGuids;

  @override
  Future<DeviceState> build() async {
    final registry = DeviceRegistry();
    for (final dev in devices) {
      final incompatible = incompatibleGuids.contains(dev.guid);
      registry.addDevice(
        BaseDeviceInfo.fromDevice(dev),
        .direct,
        incompatible ? const AppVersion('1.0.0', '20') : const AppVersion('2.0.0', '100'),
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

/// 记录发送设备的传输中枢替身。
class _FakeFileTransferNotifier extends FileTransferNotifier {
  final sent = <String>[];

  @override
  List<FileTransferTask> build() => const [];

  @override
  Future<void> sendFiles(BaseDeviceInfo device, List<PendingTransferFile> files) async {
    sent.add(device.guid);
  }
}

/// 构造已配对设备。
Device _device(String guid, String name) {
  return Device(guid: guid, devName: name, uid: 0, type: 'Android', isPaired: true);
}


/// 本机设备信息：版本与测试设备兼容。
LocalDeviceInfo _localDeviceInfo() {
  return LocalDeviceInfo(
    baseDeviceInfo: BaseDeviceInfo(guid: 'self', name: 'Self', type: PlatformType('Windows')),
    appVersion: const AppVersion('2.0.0', '100'),
    androidOsVersion: 0,
    localName: 'Self',
    self: unknownDevice(),
  );
}

void main() {
  test('每次进入发送面板按唯一在线设备重置选中', () async {
    final container = ProviderContainer(
      overrides: [
        deviceProvider.overrideWith(() => _FakeDeviceNotifier([_device('a', 'Laptop')])),
        fileTransferProvider.overrideWith(_FakeFileTransferNotifier.new),
        localDeviceInfoProvider.overrideWith((ref) async => _localDeviceInfo()),
      ],
    );
    addTearDown(container.dispose);
    await container.read(deviceProvider.future);
    await container.read(localDeviceInfoProvider.future);
    final compose = container.read(sendComposeProvider.notifier);

    compose.openOverlay();
    expect(container.read(sendComposeProvider).selectedDevIds, {'a'});

    compose.closeOverlay();
    compose.clearDevices();
    compose.openOverlay();
    expect(container.read(sendComposeProvider).selectedDevIds, {'a'});
  });

  test('版本不兼容的在线设备不参与默认选中与提交发送', () async {
    final transfer = _FakeFileTransferNotifier();
    final container = ProviderContainer(
      overrides: [
        deviceProvider.overrideWith(
          () => _FakeDeviceNotifier(
            [_device('a', 'Laptop'), _device('b', 'OldPhone')],
            incompatibleGuids: {'b'},
          ),
        ),
        fileTransferProvider.overrideWith(() => transfer),
        localDeviceInfoProvider.overrideWith((ref) async => _localDeviceInfo()),
      ],
    );
    addTearDown(container.dispose);
    await container.read(deviceProvider.future);
    await container.read(localDeviceInfoProvider.future);
    final compose = container.read(sendComposeProvider.notifier);

    compose.openOverlay();
    expect(container.read(sendComposeProvider).selectedDevIds, {'a'});

    compose.addFiles([
      const PendingTransferFile(filePath: '/tmp/a.txt', fileName: 'a.txt', size: 1),
    ]);
    compose.setSelectedDevices(['b']);
    expect(await compose.submit(), isFalse);
    expect(transfer.sent, isEmpty);

    compose.setSelectedDevices(['a', 'b']);
    expect(await compose.submit(), isTrue);
    expect(transfer.sent, ['a']);
  });
}
