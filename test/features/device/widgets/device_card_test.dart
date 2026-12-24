import 'dart:math';

import 'package:clipshare/core/database/tables/device.dart';
import 'package:clipshare/features/device/widgets/device_card.dart';
import 'package:clipshare/features/device/widgets/device_connection_badge.dart';
import 'package:clipshare/features/device/widgets/device_platform_icon.dart';
import 'package:clipshare/features/device/widgets/device_scan_card.dart';
import 'package:clipshare/l10n/l10n.dart';
import 'package:clipshare/shared/enums/transport_protocol.dart';
import 'package:clipshare/shared/models/app/version.dart';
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

Widget _wrap(Widget child, {double width = 360}) {
  return MaterialApp(
    theme: CTheme.light(material: const CMaterialConfig(useBlur: false)),
    home: Scaffold(
      body: Center(
        child: SizedBox(width: width, child: child),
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
  AppVersion selfVersion = _selfVersion,
  AppVersion selfMinVersion = _selfVersion,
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
    selfVersion: selfVersion,
    selfMinVersion: selfMinVersion,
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

    testWidgets('远端版本不低于本机最低兼容版本且满足远端下限时视为兼容', (tester) async {
      await tester.pumpWidget(
        _wrap(
          _card(
            isPaired: true,
            isConnected: true,
            minVersion: const AppVersion('1.5.5', '155'),
            targetVersion: const AppVersion('1.8.0', '180'),
            selfVersion: const AppVersion('2.0.0', '200'),
            selfMinVersion: const AppVersion('1.5.5', '155'),
          ),
        ),
      );

      expect(find.text(l10n.notCompatible), findsNothing);
    });

    testWidgets('本机版本低于远端最低要求时视为不兼容', (tester) async {
      await tester.pumpWidget(
        _wrap(
          _card(
            isPaired: true,
            isConnected: true,
            minVersion: const AppVersion('2.1.0', '210'),
            targetVersion: const AppVersion('2.1.0', '210'),
            selfVersion: const AppVersion('2.0.0', '200'),
            selfMinVersion: const AppVersion('1.5.5', '155'),
          ),
        ),
      );

      expect(find.text(l10n.notCompatible), findsOneWidget);
    });

    testWidgets('两行信息分置信息区上下两端，行距由信息区最小高度减去两行高度得到', (tester) async {
      await tester.pumpWidget(_wrap(_card(isPaired: true, isConnected: true)));
      final sp = tester.element(find.byType(DeviceCard)).cSpacings;
      final iconHeight = tester.getSize(find.byType(DevicePlatformIcon)).height;
      final cardHeight = tester.getSize(find.byType(DeviceCard)).height;
      expect(cardHeight, max(iconHeight, deviceCardInfoMinHeight) + sp.sp3 * 2);

      final name = tester.getRect(find.text('Pixel'));
      final platform = tester.getRect(find.text('Android'));
      final statusIcon = tester.getRect(find.byIcon(Icons.router_outlined));
      final statusLabel = tester.getRect(find.text(l10n.directConnect));
      expect(platform.top - name.bottom, deviceCardInfoMinHeight - name.height - platform.height);
      expect(statusLabel.top - statusIcon.bottom, deviceCardInfoMinHeight - statusIcon.height - statusLabel.height);
    });

    testWidgets('副行换行时信息区随内容撑高且不溢出', (tester) async {
      await tester.pumpWidget(_wrap(_card(isPaired: true, isConnected: true)));
      final plainHeight = tester.getSize(find.byType(DeviceCard)).height;

      await tester.pumpWidget(
        _wrap(_card(isPaired: true, isConnected: false, isReconnecting: true), width: 400),
      );
      expect(tester.takeException(), isNull);
      expect(tester.getSize(find.byType(DeviceCard)).height, greaterThan(plainHeight));
    });

    testWidgets('与发现占位卡等高', (tester) async {
      await tester.pumpWidget(_wrap(_card(isPaired: true, isConnected: true)));
      final cardHeight = tester.getSize(find.byType(DeviceCard)).height;

      await tester.pumpWidget(_wrap(const DeviceScanCard()));
      expect(tester.getSize(find.byType(DeviceScanCard)).height, cardHeight);

      // 卸载以停止轮播计时器。
      await tester.pumpWidget(const SizedBox.shrink());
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
