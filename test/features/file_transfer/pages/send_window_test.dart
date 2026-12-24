// ignore_for_file: implementation_imports, invalid_use_of_internal_member
import 'package:clipshare/core/database/tables/device.dart';
import 'package:clipshare/core/platform/desktop/window/popup_window/popup_window_slot.dart';
import 'package:clipshare/core/platform/desktop/window/popup_window/popup_windows_provider.dart';
import 'package:clipshare/core/services/device/device_provider.dart';
import 'package:clipshare/core/services/device/device_registry.dart';
import 'package:clipshare/core/services/device/local_device_info.dart';
import 'package:clipshare/core/services/device/local_device_info_provider.dart';
import 'package:clipshare/core/services/transport/file/file_transfer_provider.dart';
import 'package:clipshare/core/services/transport/file/models/file_transfer_task.dart';
import 'package:clipshare/core/services/transport/file/models/pending_transfer_file.dart';
import 'package:clipshare/features/file_transfer/pages/send_window.dart';
import 'package:clipshare/features/file_transfer/providers/send_compose_provider.dart';
import 'package:clipshare/l10n/gen/app_localizations_en.dart';
import 'package:clipshare/l10n/l10n_global.dart';
import 'package:clipshare/shared/enums/popup_window/popup_kind.dart';
import 'package:clipshare/shared/extensions/platform_extension.dart';
import 'package:clipshare/shared/models/app/version.dart';
import 'package:clipshare/shared/utils/toast.dart';
import 'package:clipshare/shared/widgets/base/app_toast_overlay.dart';
import 'package:clipshare_ui/clipshare_ui.dart';
import 'package:flutter/src/widgets/_window.dart' as fw;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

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

/// 只记录发送入参的传输中枢替身。
class _FakeFileTransferNotifier extends FileTransferNotifier {
  final sentDevIds = <String>[];

  @override
  List<FileTransferTask> build() => const [];

  @override
  Future<void> sendFiles(BaseDeviceInfo device, List<PendingTransferFile> files) async {
    sentDevIds.add(device.guid);
  }
}

/// 测试替身：提供可控可见状态的发送弹窗槽位，避免创建原生窗口。
class _FakePopupWindows extends PopupWindows {
  late final PopupWindowSlot slot;

  @override
  Map<PopupKind, PopupWindowSlot> build() {
    slot = PopupWindowSlot(
      kind: PopupKind.send,
      title: 'Send',
      controller: _DummyWindowController(),
      window: null,
    );
    slot.visible = true;
    return Map.unmodifiable({PopupKind.send: slot});
  }

  /// 更新发送弹窗可见状态并发布槽位快照。
  void setSendVisible(bool visible) {
    slot.visible = visible;
    state = Map.unmodifiable({PopupKind.send: slot});
  }
}

/// 仅用于占位的窗口控制器，测试不触发任何原生窗口调用。
class _DummyWindowController implements fw.WindowController {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// 构造已配对设备。
Device _device(String guid, String name) {
  return Device(guid: guid, devName: name, uid: 0, type: 'Android', isPaired: true);
}

/// 构造文件待发条目。
PendingTransferFile _pendingFile(String name) {
  return PendingTransferFile(filePath: '/tmp/$name', fileName: name, size: 1024);
}

/// 构建已完成设备加载的容器，避免窗口首帧的默认选中读取到未就绪的设备表。
Future<ProviderContainer> _container({
  required List<Device> devices,
  Set<String> incompatibleGuids = const {},
  _FakeFileTransferNotifier? transfer,
  _FakePopupWindows? windows,
}) async {
  final container = ProviderContainer(
    overrides: [
      deviceProvider.overrideWith(() => _FakeDeviceNotifier(devices, incompatibleGuids: incompatibleGuids)),
      fileTransferProvider.overrideWith(() => transfer ?? _FakeFileTransferNotifier()),
      localDeviceInfoProvider.overrideWith((ref) async => _localDeviceInfo()),
      if (windows != null) popupWindowsProvider.overrideWith(() => windows),
    ],
  );
  addTearDown(container.dispose);
  await container.read(deviceProvider.future);
  await container.read(localDeviceInfoProvider.future);
  return container;
}

/// 测试宿主：384 宽等价弹窗窗口宽度，主题提供 CTheme token 扩展。
/// 弹窗窗口外壳提供窗口级 toast 作用域与宿主，这里模拟同样的包裹结构。
Widget _wrap(ProviderContainer container) {
  final controller = CToastController();
  addTearDown(controller.dispose);
  return UncontrolledProviderScope(
    container: container,
    child: MaterialApp(
      theme: CTheme.light(material: const CMaterialConfig(useBlur: false)),
      home: Scaffold(
        body: SizedBox(
          width: 384,
          height: 679,
          child: ToastScope(
            controller: controller,
            child: AppToastOverlay(
              controller: controller,
              child: const SendWindow(),
            ),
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

  testWidgets('多设备打开默认不选，溢出的设备从「更多」弹窗选择', (tester) async {
    final container = await _container(
      devices: [
        _device('a', 'Laptop'),
        _device('b', 'Phone'),
        _device('c', 'Tablet'),
        _device('d', 'Watch'),
      ],
    );
    await tester.pumpWidget(_wrap(container));
    await tester.pumpAndSettle();

    // 前三个设备平铺为 chip，第四个收进「更多」。
    expect(find.text('Laptop'), findsOneWidget);
    expect(find.text('Phone'), findsOneWidget);
    expect(find.text('Tablet'), findsOneWidget);
    expect(find.text('Watch'), findsNothing);
    expect(find.text(l10n.more), findsOneWidget);
    // 多设备打开默认不选，提交按钮禁用。
    expect(container.read(sendComposeProvider).selectedDevIds, isEmpty);
    final disabledSubmit = tester.widget<CButton>(find.widgetWithText(CButton, l10n.joinSendQueue));
    expect(disabledSubmit.onPressed, isNull);

    // 「更多」弹窗列出全部设备，勾选确认后回写到选中集合。
    await tester.tap(find.text(l10n.more));
    await tester.pumpAndSettle();
    expect(find.text(l10n.pickDevices), findsOneWidget);
    expect(find.text('Watch'), findsOneWidget);
    await tester.tap(find.text('Watch'));
    await tester.pump();
    await tester.tap(find.text(l10n.confirm));
    await tester.pumpAndSettle();
    expect(container.read(sendComposeProvider).selectedDevIds, {'d'});
  });

  testWidgets('唯一在线设备打开时自动选中，点击 chip 可取消', (tester) async {
    final container = await _container(devices: [_device('a', 'Laptop')]);
    await tester.pumpWidget(_wrap(container));
    await tester.pumpAndSettle();

    expect(container.read(sendComposeProvider).selectedDevIds, {'a'});
    final chip = tester.widget<CChip>(find.widgetWithText(CChip, 'Laptop'));
    expect(chip.selected, isTrue);

    await tester.tap(find.text('Laptop'));
    await tester.pumpAndSettle();
    expect(container.read(sendComposeProvider).selectedDevIds, isEmpty);
  });

  testWidgets('待发文件可移除，移除后回到空态', (tester) async {
    final container = await _container(devices: [_device('a', 'Laptop')]);
    container.read(sendComposeProvider.notifier).addFiles([_pendingFile('report.txt')]);
    await tester.pumpWidget(_wrap(container));
    await tester.pumpAndSettle();

    expect(find.text('report.txt'), findsOneWidget);
    expect(find.text(l10n.sendPendingCount('1')), findsOneWidget);
    await tester.tap(find.byIcon(Icons.close));
    await tester.pumpAndSettle();
    expect(container.read(sendComposeProvider).files, isEmpty);
    expect(find.text(l10n.dragFileToSend), findsOneWidget);
  });

  testWidgets('待发文件标题末端提供一键清空按钮，清空后回到空态', (tester) async {
    final container = await _container(devices: [_device('a', 'Laptop')]);
    container.read(sendComposeProvider.notifier).addFiles([
      _pendingFile('report.txt'),
      _pendingFile('photo.jpg'),
    ]);
    await tester.pumpWidget(_wrap(container));
    await tester.pumpAndSettle();

    expect(find.text(l10n.sendPendingCount('2')), findsOneWidget);
    await tester.tap(find.byIcon(Icons.clear_all_outlined));
    await tester.pumpAndSettle();
    expect(container.read(sendComposeProvider).files, isEmpty);
    expect(find.text(l10n.sendPendingCount('0')), findsOneWidget);
    expect(find.text(l10n.dragFileToSend), findsOneWidget);
  });

  testWidgets('弹窗隐藏/关闭时清空待发文件，重新显示时重置默认设备选中', (tester) async {
    final windows = _FakePopupWindows();
    final container = await _container(
      devices: [_device('a', 'Laptop')],
      windows: windows,
    );
    container.read(sendComposeProvider.notifier).addFiles([_pendingFile('report.txt')]);
    await tester.pumpWidget(_wrap(container));
    await tester.pumpAndSettle();
    expect(container.read(sendComposeProvider).files, hasLength(1));

    windows.setSendVisible(false);
    await tester.pumpAndSettle();
    expect(container.read(sendComposeProvider).files, isEmpty);

    container.read(sendComposeProvider.notifier).addFiles([_pendingFile('draft.txt')]);
    expect(container.read(sendComposeProvider).files, hasLength(1));

    windows.setSendVisible(true);
    await tester.pumpAndSettle();
    expect(container.read(sendComposeProvider).selectedDevIds, {'a'});
  });

  testWidgets('提交后文件入队并清空清单，提示成功', (tester) async {
    final transfer = _FakeFileTransferNotifier();
    final container = await _container(
      devices: [_device('a', 'Laptop')],
      transfer: transfer,
    );
    container.read(sendComposeProvider.notifier).addFiles([_pendingFile('report.txt')]);
    await tester.pumpWidget(_wrap(container));
    await tester.pumpAndSettle();

    final enabledSubmit = tester.widget<CButton>(find.widgetWithText(CButton, l10n.joinSendQueue));
    expect(enabledSubmit.onPressed, isNotNull);
    await tester.tap(find.text(l10n.joinSendQueue));
    await tester.pump();
    await tester.pump();

    expect(transfer.sentDevIds, ['a']);
    expect(container.read(sendComposeProvider).files, isEmpty);
    expect(find.text(l10n.startSendFileToast), findsOneWidget);
    // 延迟关闭与 toast 退场计时结束；测试环境没有原生窗口 id，隐藏窗口退化为无操作。
    await tester.pump(const Duration(seconds: 2));
    await tester.pump(const Duration(milliseconds: 200));
    await tester.pumpAndSettle();
  });

  testWidgets('版本不兼容的在线设备不出现在发送候选', (tester) async {
    final container = await _container(
      devices: [_device('a', 'Laptop'), _device('b', 'OldPhone')],
      incompatibleGuids: {'b'},
    );
    container.read(sendComposeProvider.notifier).addFiles([_pendingFile('report.txt')]);
    await tester.pumpWidget(_wrap(container));
    await tester.pumpAndSettle();

    expect(find.text('Laptop'), findsOneWidget);
    expect(find.text('OldPhone'), findsNothing);
    expect(container.read(sendComposeProvider).selectedDevIds, {'a'});
  });
}
