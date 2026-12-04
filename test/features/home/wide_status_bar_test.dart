import 'package:clipshare/features/home/widgets/wide_status_bar.dart';
import 'package:clipshare/l10n/l10n.dart';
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
    var onlineTapped = false;
    await tester.pumpWidget(
      _wrap(
        WideStatusBar(
          onlineCount: 2,
          syncing: false,
          syncSeq: 0,
          syncTotal: 0,
          transferring: false,
          transferPercent: 0,
          version: 'v1.5.5',
          onOnlineTap: () => onlineTapped = true,
        ),
      ),
    );

    expect(find.text('2'), findsOneWidget);
    expect(find.text('v1.5.5'), findsOneWidget);
    expect(find.text(l10n.homeAppBarSyncingProgressText), findsNothing);

    await tester.tap(find.byType(CDeviceTag));
    expect(onlineTapped, isTrue);
  });

  testWidgets('同步进行中显示同步计数', (tester) async {
    await tester.pumpWidget(
      _wrap(
        const WideStatusBar(
          onlineCount: 0,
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
          onlineCount: 1,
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
  });
}