import 'package:clipshare/core/services/transport/file/enums/file_transfer_direction.dart';
import 'package:clipshare/core/services/transport/file/enums/file_transfer_state.dart';
import 'package:clipshare/core/services/transport/file/file_transfer_provider.dart';
import 'package:clipshare/core/services/transport/file/models/file_transfer_task.dart';
import 'package:clipshare/features/file_transfer/widgets/transfer_queue_dialog.dart';
import 'package:clipshare/l10n/l10n.dart';
import 'package:clipshare/shared/utils/dialog.dart';
import 'package:clipshare_ui/clipshare_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

/// 固定任务清单的传输中枢替身，终止操作只记录任务 id。
class _FakeFileTransferNotifier extends FileTransferNotifier {
  _FakeFileTransferNotifier(this.initialTasks);

  final List<FileTransferTask> initialTasks;
  final canceledIds = <String>[];
  final clearedDirections = <FileTransferDirection?>[];

  @override
  List<FileTransferTask> build() {
    return initialTasks;
  }

  @override
  void cancelTask(String taskId) {
    canceledIds.add(taskId);
  }

  @override
  void clearFailed([FileTransferDirection? direction]) {
    clearedDirections.add(direction);
  }
}

FileTransferTask _task({
  required String id,
  required FileTransferDirection direction,
  required String fileName,
  FileTransferState state = .transferring,
  int transferredBytes = 0,
  double speed = 0,
}) {
  return FileTransferTask(
    id: id,
    direction: direction,
    devId: direction == .send ? 'dev-send' : 'dev-receive',
    devName: direction == .send ? 'Laptop' : 'Phone',
    fileName: fileName,
    localPath: 'C:/tmp/$fileName',
    totalSize: 2048,
    fileId: id.hashCode,
    groupKey: null,
    state: state,
    transferredBytes: transferredBytes,
    speed: speed,
  );
}

Widget _wrap(Widget child, FileTransferNotifier notifier) {
  return ProviderScope(
    overrides: [fileTransferProvider.overrideWith(() => notifier)],
    child: MaterialApp(
      theme: CTheme.light(material: const CMaterialConfig(useBlur: false)),
      home: Scaffold(
        body: SizedBox(
          width: 800,
          height: 480,
          child: child,
        ),
      ),
    ),
  );
}

void main() {
  testWidgets('发送/接收分段展示任务与方向副行，停止钮终止对应任务', (tester) async {
    final notifier = _FakeFileTransferNotifier([
      _task(
        id: 'send-1',
        direction: .send,
        fileName: 'docs/report.zip',
        transferredBytes: 1024,
        speed: 512,
      ),
      _task(
        id: 'receive-1',
        direction: .receive,
        fileName: 'photo.png',
        transferredBytes: 512,
      ),
    ]);
    await tester.pumpWidget(
      _wrap(
        const TransferQueueContent(),
        notifier,
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text(l10n.transferQueueSendTab(1)), findsOneWidget);
    expect(find.text(l10n.transferQueueReceiveTab(1)), findsOneWidget);
    expect(find.text('report.zip'), findsOneWidget);
    expect(find.text(l10n.transferQueueTo('Laptop')), findsOneWidget);
    expect(find.byType(CXferBar), findsOneWidget);

    await tester.tap(find.byIcon(Icons.stop_rounded));
    expect(notifier.canceledIds, ['send-1']);

    await tester.tap(find.text(l10n.transferQueueReceiveTab(1)));
    await tester.pumpAndSettle();
    expect(find.text('photo.png'), findsOneWidget);
    expect(find.text(l10n.transferQueueFrom('Phone')), findsOneWidget);
  });

  testWidgets('对应方向无任务时展示该方向的空态', (tester) async {
    final notifier = _FakeFileTransferNotifier([
      _task(
        id: 'send-2',
        direction: .send,
        fileName: 'note.txt',
        state: .pending,
      ),
    ]);
    await tester.pumpWidget(
      _wrap(
        const TransferQueueContent(),
        notifier,
      ),
    );
    await tester.pumpAndSettle();

    // 进度条前景/背景各渲染一份文本，排队状态会出现两处。
    expect(find.text(l10n.waitingTransfer), findsWidgets);

    await tester.tap(find.text(l10n.transferQueueReceiveTab(0)));
    await tester.pumpAndSettle();
    expect(find.text(l10n.transferQueueEmptyReceive), findsOneWidget);
  });

  testWidgets('存在失败或取消任务时可清除当前方向', (tester) async {
    final notifier = _FakeFileTransferNotifier([
      _task(
        id: 'send-failed',
        direction: .send,
        fileName: 'broken.zip',
        state: .error,
      ),
      _task(
        id: 'receive-canceled',
        direction: .receive,
        fileName: 'canceled.zip',
        state: .canceled,
      ),
    ]);
    await tester.pumpWidget(
      _wrap(
        const TransferQueueContent(),
        notifier,
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text(l10n.clearFailedTransfers));
    expect(notifier.clearedDirections, [FileTransferDirection.send]);

    await tester.tap(find.text(l10n.transferQueueReceiveTab(1)));
    await tester.pumpAndSettle();
    await tester.tap(find.text(l10n.clearFailedTransfers));
    expect(notifier.clearedDirections, [
      FileTransferDirection.send,
      FileTransferDirection.receive,
    ]);
  });

  testWidgets('计算摘要与校验中展示对应文案，文件损坏计入可清除范围', (tester) async {
    final notifier = _FakeFileTransferNotifier([
      _task(id: 'send-hashing', direction: .send, fileName: 'big.iso', state: .hashing),
      _task(id: 'receive-verifying', direction: .receive, fileName: 'movie.mkv', state: .verifying, transferredBytes: 2048),
      _task(id: 'receive-corrupted', direction: .receive, fileName: 'bad.zip', state: .corrupted, transferredBytes: 2048),
    ]);
    await tester.pumpWidget(
      _wrap(
        const TransferQueueContent(),
        notifier,
      ),
    );
    await tester.pumpAndSettle();

    // 进度条前景/背景各渲染一份文本，文案会出现两处。
    expect(find.text(l10n.transferCalculating), findsNWidgets(2));
    // 接收向有损坏任务，清除钮在发送向不出现。
    expect(find.text(l10n.clearFailedTransfers), findsNothing);

    await tester.tap(find.text(l10n.transferQueueReceiveTab(2)));
    await tester.pumpAndSettle();
    expect(find.text(l10n.transferVerifying), findsNWidgets(2));
    // 损坏文案出现在进度条两层与行尾。
    expect(find.text(l10n.transferCorrupted), findsNWidgets(3));
    expect(find.text(l10n.failed), findsNothing);
    expect(find.text(l10n.clearFailedTransfers), findsOneWidget);
  });

  testWidgets('弹窗底部动作是选择文件按钮并带图标', (tester) async {
    final notifier = _FakeFileTransferNotifier(const []);
    late BuildContext hostContext;
    await tester.pumpWidget(
      ProviderScope(
        overrides: [fileTransferProvider.overrideWith(() => notifier)],
        child: MaterialApp(
          theme: CTheme.light(material: const CMaterialConfig(useBlur: false)),
          home: Scaffold(
            body: Builder(
              builder: (context) {
                hostContext = context;
                return const SizedBox.expand();
              },
            ),
          ),
        ),
      ),
    );
    try {
      showTransferQueueDialog(hostContext);
      await tester.pumpAndSettle();
      expect(find.text(l10n.transferQueue), findsOneWidget);
      final chooseButton = find.widgetWithText(CButton, l10n.chooseFromLocal);
      expect(chooseButton, findsOneWidget);
      expect(
        find.descendant(of: chooseButton, matching: find.byIcon(Icons.folder_open)),
        findsOneWidget,
      );
      // 默认“确定”按钮不再出现。
      expect(find.text(l10n.dialogConfirmText), findsNothing);
    } finally {
      await dialogManager.closeAll();
      await tester.pumpAndSettle();
    }
  });
}
