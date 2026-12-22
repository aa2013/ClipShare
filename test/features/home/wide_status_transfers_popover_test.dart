import 'package:clipshare/core/services/transport/file/enums/file_transfer_state.dart';
import 'package:clipshare/features/home/widgets/status_bar/wide_status_transfer.dart';
import 'package:clipshare/features/home/widgets/status_bar/wide_status_transfers_popover.dart';
import 'package:clipshare/l10n/l10n.dart';
import 'package:clipshare_ui/clipshare_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

/// 测试用传输速度：1.2 MB/s。
const _speed = 1.2 * 1024 * 1024;

Widget _wrap(Widget child) {
  return MaterialApp(
    theme: CTheme.light(material: const CMaterialConfig(useBlur: false)),
    home: Scaffold(
      body: Align(alignment: Alignment.bottomCenter, child: child),
    ),
  );
}

void main() {
  testWidgets('传输弹层展示进行中文件，底部只保留队列入口', (tester) async {
    var queueCount = 0;
    await tester.pumpWidget(
      _wrap(
        WideStatusTransfersPopover(
          transfers: const [
            WideStatusTransfer(
              id: 'task-1',
              name: 'report.zip',
              percent: 42,
              speed: _speed,
              state: FileTransferState.transferring,
              cancellable: true,
            ),
          ],
          onOpenQueue: () => queueCount++,
          trigger: const Text('status-trigger'),
        ),
      ),
    );

    expect(find.text('report.zip'), findsNothing);

    await tester.tap(find.text('status-trigger'));
    await tester.pumpAndSettle();
    expect(find.text('report.zip'), findsOneWidget);
    expect(find.text('1.20 MB/s'), findsOneWidget);

    expect(find.text(l10n.sendFiles), findsNothing);
    await tester.tap(find.text(l10n.transferQueue));
    await tester.pumpAndSettle();
    expect(queueCount, 1);
  });

  testWidgets('完成态任务行展示传输完成文案', (tester) async {
    await tester.pumpWidget(
      _wrap(
        const WideStatusTransfersPopover(
          transfers: [
            WideStatusTransfer(
              id: 'task-1',
              name: 'report.zip',
              percent: 100,
              state: FileTransferState.done,
            ),
          ],
          trigger: Text('status-trigger'),
        ),
      ),
    );

    await tester.tap(find.text('status-trigger'));
    await tester.pumpAndSettle();

    expect(find.text('report.zip'), findsOneWidget);
    expect(find.text(l10n.transferComplete), findsOneWidget);
  });

  testWidgets('无任务时展示空态但仍提供队列入口', (tester) async {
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
    expect(find.text(l10n.sendFiles), findsNothing);
    expect(find.text(l10n.transferQueue), findsOneWidget);
  });
}
