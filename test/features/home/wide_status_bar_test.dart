import 'package:clipshare/features/home/widgets/status_bar/wide_status_bar.dart';
import 'package:clipshare/features/home/widgets/status_bar/wide_status_device.dart';
import 'package:clipshare/features/home/widgets/status_bar/wide_status_transfer.dart';
import 'package:clipshare/features/home/widgets/status_bar/wide_status_transfer_tag.dart';
import 'package:clipshare/l10n/l10n.dart';
import 'package:clipshare/shared/enums/transport_protocol.dart';
import 'package:clipshare/shared/extensions/platform_extension.dart';
import 'package:clipshare/shared/models/app/version.dart';
import 'package:clipshare_ui/clipshare_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

/// 关闭 Beta 的标记：底栏按传入的 version 展示。
const _noBeta = BetaInfo(false, '', 0);

/// 开启 Beta 的标记：底栏改展示 Beta 名称并带徽标。
const _beta = BetaInfo(true, '2.0.0', 2026121701);

/// 用主题与 Scaffold 承载底栏，模拟宽屏主页的宿主环境。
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
          betaInfo: _noBeta,
          version: 'v1.5.5',
        ),
      ),
    );

    expect(find.text('2'), findsOneWidget);
    expect(find.text('v1.5.5'), findsOneWidget);
    expect(find.text(l10n.homeAppBarSyncingProgressText), findsNothing);
  });

  testWidgets('Beta 版本在右下角展示 Beta 标识', (tester) async {
    await tester.pumpWidget(
      _wrap(
        const WideStatusBar(
          devices: [],
          syncing: false,
          syncSeq: 0,
          syncTotal: 0,
          betaInfo: _beta,
          version: 'v1.5.5',
        ),
      ),
    );

    expect(find.text('Beta'), findsOneWidget);
    expect(find.text(_beta.name), findsOneWidget);
  });

  testWidgets('非 Beta 版本不展示 Beta 标识', (tester) async {
    await tester.pumpWidget(
      _wrap(
        const WideStatusBar(
          devices: [],
          syncing: false,
          syncSeq: 0,
          syncTotal: 0,
          betaInfo: _noBeta,
          version: 'v1.5.5',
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
          betaInfo: _noBeta,
        ),
      ),
    );

    expect(find.text(l10n.homeAppBarSyncingProgressText), findsOneWidget);
    expect(find.text('2/5'), findsOneWidget);
  });

  testWidgets('传输状态卡展示任务数且版本号保持可见', (tester) async {
    await tester.pumpWidget(
      _wrap(
        const WideStatusBar(
          devices: [],
          syncing: false,
          syncSeq: 0,
          syncTotal: 0,
          betaInfo: _noBeta,
          transfers: [
            WideStatusTransfer(
              id: '1',
              name: 'report.zip',
              percent: 42,
              speedText: '1.2 MB/s',
              cancellable: true,
            ),
          ],
          version: 'v1.5.5',
        ),
      ),
    );

    expect(find.text('1'), findsOneWidget);
    expect(find.text('v1.5.5'), findsOneWidget);
  });

  testWidgets('展开传输弹层显示文件名、速度与队列入口', (tester) async {
    await tester.pumpWidget(
      _wrap(
        const WideStatusBar(
          devices: [],
          syncing: false,
          syncSeq: 0,
          syncTotal: 0,
          betaInfo: _noBeta,
          transfers: [
            WideStatusTransfer(
              id: '1',
              name: 'report.zip',
              percent: 42,
              speedText: '1.2 MB/s',
              cancellable: true,
            ),
          ],
          version: 'v1.5.5',
        ),
      ),
    );

    await tester.tap(find.byType(WideStatusTransferTag));
    await tester.pumpAndSettle();

    expect(find.text('report.zip'), findsOneWidget);
    expect(find.text('1.2 MB/s'), findsOneWidget);
    expect(find.text(l10n.transferQueue), findsOneWidget);
  });
}
