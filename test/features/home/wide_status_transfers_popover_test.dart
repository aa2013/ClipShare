import 'package:clipshare/features/home/widgets/status_bar/wide_status_transfer.dart';
import 'package:clipshare/features/home/widgets/status_bar/wide_status_transfers_popover.dart';
import 'package:clipshare/l10n/l10n.dart';
import 'package:clipshare_ui/clipshare_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

Widget _wrap(Widget child) {
  return MaterialApp(
    theme: CTheme.light(material: const CMaterialConfig(useBlur: false)),
    home: Scaffold(
      body: Align(alignment: Alignment.bottomCenter, child: child),
    ),
  );
}

void main() {
  testWidgets('传输弹层展示进行中文件，底部入口分别触发发送与队列', (tester) async {
    var sendCount = 0;
    var queueCount = 0;
    await tester.pumpWidget(
      _wrap(
        WideStatusTransfersPopover(
          transfers: const [
            WideStatusTransfer(
              id: 'task-1',
              name: 'report.zip',
              percent: 42,
              speedText: '1.2 MB/s',
              cancellable: true,
            ),
          ],
          onSendFiles: () => sendCount++,
          onOpenQueue: () => queueCount++,
          trigger: const Text('status-trigger'),
        ),
      ),
    );

    expect(find.text('report.zip'), findsNothing);

    await tester.tap(find.text('status-trigger'));
    await tester.pumpAndSettle();
    expect(find.text('report.zip'), findsOneWidget);
    expect(find.text('1.2 MB/s'), findsOneWidget);

    await tester.tap(find.text(l10n.sendFiles));
    await tester.pumpAndSettle();
    expect(sendCount, 1);

    await tester.tap(find.text('status-trigger'));
    await tester.pumpAndSettle();
    await tester.tap(find.text(l10n.transferQueue));
    await tester.pumpAndSettle();
    expect(queueCount, 1);
  });

  testWidgets('无任务时展示空态但仍提供发送与队列入口', (tester) async {
    await tester.pumpWidget(
      _wrap(
        const WideStatusTransfersPopover(
          transfers: [],
          trigger: Text('status-trigger'),
        ),
      ),
    );

    await tester.tap(find.text('status-trigger'));
    await tester.pumpAndSettle();

    expect(find.text(l10n.noActiveTransfers), findsOneWidget);
    expect(find.text(l10n.sendFiles), findsOneWidget);
    expect(find.text(l10n.transferQueue), findsOneWidget);
  });
}
