import 'package:clipshare/features/home/widgets/status_bar/wide_status_bar.dart';
import 'package:clipshare/features/home/widgets/status_bar/wide_status_device.dart';
import 'package:clipshare/l10n/l10n.dart';
import 'package:clipshare/shared/enums/transport_protocol.dart';
import 'package:clipshare/shared/extensions/platform_extension.dart';
import 'package:clipshare_ui/clipshare_ui.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Widget _wrap(Widget child) {
  return MaterialApp(
    theme: CTheme.light(material: const CMaterialConfig(useBlur: false)),
    home: Scaffold(
      body: Align(alignment: Alignment.bottomCenter, child: child),
    ),
  );
}

void main() {
  testWidgets('空闲时显示在线设备与版本号', (tester) async {
    await tester.pumpWidget(
      _wrap(
        WideStatusBar(
          devices: [
            WideStatusDevice(
              name: 'Device A',
              platform: PlatformType.windows,
              protocol: TransportProtocol.direct,
            ),
            WideStatusDevice(
              name: 'Device B',
              platform: PlatformType.android,
              protocol: TransportProtocol.server,
            ),
          ],
          syncing: false,
          syncSeq: 0,
          syncTotal: 0,
          transferring: false,
          transferPercent: 0,
          version: 'v1.5.5',
        ),
      ),
    );

    expect(find.text('2'), findsOneWidget);
    expect(find.text('v1.5.5'), findsOneWidget);
    expect(find.text(l10n.homeAppBarSyncingProgressText), findsNothing);
    expect(find.byType(CDeviceTag), findsOneWidget);
  });

  testWidgets('Beta 版本在右下角展示 Beta 标识', (tester) async {
    await tester.pumpWidget(
      _wrap(
        const WideStatusBar(
          devices: [],
          syncing: false,
          syncSeq: 0,
          syncTotal: 0,
          transferring: false,
          transferPercent: 0,
          version: 'v1.5.5',
        ),
      ),
    );

    expect(find.text('Beta'), findsOneWidget);
  });

  testWidgets('非 Beta 版本不展示 Beta 标识', (tester) async {
    await tester.pumpWidget(
      _wrap(
        const WideStatusBar(
          devices: [],
          syncing: false,
          syncSeq: 0,
          syncTotal: 0,
          transferring: false,
          transferPercent: 0,
          version: 'v1.5.5',
          beta: false,
        ),
      ),
    );

    expect(find.text('Beta'), findsNothing);
  });

  testWidgets('同步进行中显示同步计数', (tester) async {
    await tester.pumpWidget(
      _wrap(
        const WideStatusBar(
          devices: [],
          syncing: true,
          syncSeq: 2,
          syncTotal: 5,
          transferring: false,
          transferPercent: 0,
        ),
      ),
    );

    expect(find.text(l10n.homeAppBarSyncingProgressText), findsOneWidget);
    expect(find.text('2/5'), findsOneWidget);
  });

  testWidgets('传输中显示进度与速度，隐藏版本号', (tester) async {
    await tester.pumpWidget(
      _wrap(
        const WideStatusBar(
          devices: [],
          syncing: false,
          syncSeq: 0,
          syncTotal: 0,
          transferring: true,
          transferPercent: 42,
          transferSpeed: '1.2 MB/s',
          version: 'v1.5.5',
        ),
      ),
    );

    expect(find.text(l10n.fileTransferring), findsOneWidget);
    expect(find.text('· 1.2 MB/s'), findsOneWidget);
    expect(find.text('v1.5.5'), findsNothing);
    expect(find.text('Beta'), findsOneWidget);
  });
}
