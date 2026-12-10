import 'package:clipshare/core/database/tables/device.dart';
import 'package:clipshare/features/device/widgets/device_card.dart';
import 'package:clipshare/features/device/widgets/device_connection_badge.dart';
import 'package:clipshare/features/device/widgets/device_platform_icon.dart';
import 'package:clipshare/features/device/widgets/device_scan_card.dart';
import 'package:clipshare/l10n/l10n.dart';
import 'package:clipshare/shared/enums/transport_protocol.dart';
import 'package:clipshare/shared/models/version.dart';
import 'package:clipshare_ui/clipshare_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

const _selfVersion = AppVersion('1.5.5', '155');

Device _device({String type = 'Android'}) {
  return Device(
    guid: 'device-guid',
    devName: 'Pixel',
    uid: 0,
    type: type,
    isPaired: true,
  );
}

Widget _wrap(Widget child) {
  return MaterialApp(
    theme: CTheme.light(material: const CMaterialConfig(useBlur: false)),
    home: Scaffold(
      body: Center(
        child: SizedBox(width: 360, child: child),
      ),
    ),
  );
}

DeviceCard _card({
  required bool isPaired,
  required bool isConnected,
  bool isReconnecting = false,
  bool isConnecting = false,
  AppVersion? minVersion,
  AppVersion? targetVersion,
  TransportProtocol protocol = TransportProtocol.direct,
}) {
  return DeviceCard(
    device: _device(),
    isPaired: isPaired,
    isConnected: isConnected,
    isReconnecting: isReconnecting,
    isConnecting: isConnecting,
    minVersion: minVersion,
    targetVersion: targetVersion,
    selfVersion: _selfVersion,
    selfMinVersion: _selfVersion,
    protocol: protocol,
  );
}

void main() {
  group('DeviceCard', () {
    testWidgets('在线已配对卡展示名称、平台名与协议列', (tester) async {
      await tester.pumpWidget(_wrap(_card(isPaired: true, isConnected: true)));

      expect(find.text('Pixel'), findsOneWidget);
      expect(find.text('Android'), findsOneWidget);
      expect(find.text(l10n.directConnect), findsOneWidget);
      expect(find.byIcon(Icons.edit_note), findsNothing);
    });

    testWidgets('离线卡协议列显示离线图标与文案', (tester) async {
      await tester.pumpWidget(_wrap(_card(isPaired: true, isConnected: false)));

      expect(find.text(l10n.disconnected), findsOneWidget);
      expect(find.byIcon(Icons.cloud_off_outlined), findsOneWidget);
    });

    testWidgets('重连中优先于连接中展示', (tester) async {
      await tester.pumpWidget(
        _wrap(_card(isPaired: true, isConnected: false, isReconnecting: true, isConnecting: true)),
      );

      expect(find.text(l10n.devicePageReconnecting), findsOneWidget);
      expect(find.text(l10n.connecting), findsNothing);
    });

    testWidgets('重连/连接中徽标旋转改用线性采样避免抖动', (tester) async {
      await tester.pumpWidget(
        _wrap(_card(isPaired: true, isConnected: false, isConnecting: true)),
      );

      final transition = tester.widget<RotationTransition>(
        find.descendant(
          of: find.byType(DeviceConnectionBadge),
          matching: find.byType(RotationTransition),
        ),
      );
      expect(transition.filterQuality, FilterQuality.medium);
    });

    testWidgets('发现卡同样渲染协议列', (tester) async {
      await tester.pumpWidget(
        _wrap(_card(isPaired: false, isConnected: true, protocol: TransportProtocol.server)),
      );

      expect(find.text(l10n.forward), findsOneWidget);
      expect(find.byIcon(Icons.edit_note), findsNothing);
    });

    testWidgets('版本不兼容时展示提示', (tester) async {
      await tester.pumpWidget(
        _wrap(
          _card(
            isPaired: true,
            isConnected: true,
            minVersion: const AppVersion('2.0.0', '200'),
            targetVersion: const AppVersion('3.0.0', '300'),
          ),
        ),
      );

      expect(find.text(l10n.notCompatible), findsOneWidget);
      expect(find.byIcon(Icons.info_outline), findsOneWidget);
    });
  });

  group('DeviceScanCard', () {
    testWidgets('展示两行骨架并轮播平台图标', (tester) async {
      await tester.pumpWidget(_wrap(const DeviceScanCard()));

      expect(find.byType(CSkeleton), findsNWidgets(2));

      final before = tester.widget<DevicePlatformIcon>(find.byType(DevicePlatformIcon)).iconData;
      await tester.pump(const Duration(milliseconds: 2000));
      final after = tester.widget<DevicePlatformIcon>(find.byType(DevicePlatformIcon)).iconData;
      expect(after, isNot(before));

      // 卸载以停止轮播计时器。
      await tester.pumpWidget(const SizedBox.shrink());
    });
  });
}
