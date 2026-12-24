import 'package:clipshare/core/database/tables/device.dart';
import 'package:clipshare/core/services/device/device_provider.dart';
import 'package:clipshare/core/services/device/device_registry.dart';
import 'package:clipshare/core/services/device/local_device_info.dart';
import 'package:clipshare/core/services/device/local_device_info_provider.dart';
import 'package:clipshare/core/services/transport/file/models/pending_transfer_file.dart';
import 'package:clipshare/features/file_transfer/providers/send_compose_provider.dart';
import 'package:clipshare/features/file_transfer/widgets/send_files_overlay.dart';
import 'package:clipshare/l10n/gen/app_localizations_en.dart';
import 'package:clipshare/l10n/l10n.dart';
import 'package:clipshare/l10n/l10n_global.dart';
import 'package:clipshare/shared/extensions/platform_extension.dart';
import 'package:clipshare/shared/models/app/version.dart';
import 'package:clipshare/shared/utils/dialog.dart';
import 'package:clipshare_ui/clipshare_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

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
        const AppVersion('2.0.0', '100'),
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

/// 构造已配对设备。
Device _device(String guid, String name) {
  return Device(guid: guid, devName: name, uid: 0, type: 'Android', isPaired: true);
}

/// 构建已完成设备加载的容器，避免首帧读取到未就绪的设备表。
Future<ProviderContainer> _container(List<Device> devices) async {
  final container = ProviderContainer(
    overrides: [
      deviceProvider.overrideWith(() => _FakeDeviceNotifier(devices)),
      localDeviceInfoProvider.overrideWith((ref) async => _localDeviceInfo()),
    ],
  );
  addTearDown(container.dispose);
  await container.read(deviceProvider.future);
  await container.read(localDeviceInfoProvider.future);
  return container;
}

/// 测试宿主：小屏尺寸保证走纵向遮罩布局，主题提供 CTheme token 扩展。
Widget _wrap(
  ProviderContainer container, {
  VoidCallback? onPickFiles,
  VoidCallback? onSubmit,
}) {
  return UncontrolledProviderScope(
    container: container,
    child: MaterialApp(
      theme: CTheme.light(material: const CMaterialConfig(useBlur: false)),
      home: Scaffold(
        body: SizedBox(
          width: 384,
          height: 679,
          child: SendFilesOverlay(
            onPickFiles: onPickFiles ?? () {},
            onSubmit: onSubmit ?? () {},
          ),
        ),
      ),
    ),
  );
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
  setUp(() {
    l10n = AppLocalizationsEn();
  });

  testWidgets('设备 chip 平铺前三个，「更多」chip 打开设备选择弹窗', (tester) async {
    final container = await _container([
      _device('a', 'Laptop'),
      _device('b', 'Phone'),
      _device('c', 'Tablet'),
      _device('d', 'Watch'),
    ]);
    await tester.pumpWidget(_wrap(container));
    await tester.pumpAndSettle();

    expect(find.text('Laptop'), findsOneWidget);
    expect(find.text('Phone'), findsOneWidget);
    expect(find.text('Tablet'), findsOneWidget);
    expect(find.text('Watch'), findsNothing);
    expect(find.text(l10n.more), findsOneWidget);
    expect(container.read(sendComposeProvider).selectedDevIds, isEmpty);

    try {
      await tester.tap(find.text(l10n.more));
      await tester.pumpAndSettle();
      expect(find.text(l10n.pickDevices), findsOneWidget);
      expect(find.text('Watch'), findsOneWidget);
      await tester.tap(find.text('Watch'));
      await tester.pump();
      await tester.tap(find.text(l10n.confirm));
      await tester.pumpAndSettle();
    } finally {
      // 用例内关掉残留弹窗，避免影响后续用例。
      await dialogManager.closeAll();
    }
    expect(container.read(sendComposeProvider).selectedDevIds, {'d'});
  });

  testWidgets('待发文件展示并可通过标题清空，动作条回调可触发', (tester) async {
    final container = await _container([_device('a', 'Laptop')]);
    container.read(sendComposeProvider.notifier).addFiles([
      const PendingTransferFile(filePath: '/tmp/report.txt', fileName: 'report.txt', size: 1024),
    ]);
    container.read(sendComposeProvider.notifier).toggleDevice('a');
    var submitCount = 0;
    var pickCount = 0;
    await tester.pumpWidget(
      _wrap(
        container,
        onPickFiles: () => pickCount++,
        onSubmit: () => submitCount++,
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text(l10n.sendPendingCount('1')), findsOneWidget);
    expect(find.text('report.txt'), findsOneWidget);
    // 小屏发送由悬浮按钮承担，动作条不展示提交按钮。
    expect(find.text(l10n.joinSendQueue), findsNothing);
    expect(submitCount, 0);
    await tester.tap(find.text(l10n.chooseFromLocal));
    expect(pickCount, 1);

    await tester.tap(find.byIcon(Icons.clear_all_outlined));
    await tester.pumpAndSettle();
    expect(container.read(sendComposeProvider).files, isEmpty);
    expect(find.text(l10n.dragFileToSend), findsOneWidget);
  });
}
