import 'package:clipshare/core/services/transport/file/enums/file_transfer_direction.dart';
import 'package:clipshare/core/services/transport/file/enums/file_transfer_state.dart';
import 'package:clipshare/core/services/transport/file/file_transfer_provider.dart';
import 'package:clipshare/core/services/transport/file/models/file_transfer_task.dart';
import 'package:clipshare/features/file_transfer/pages/file_transfer_page.dart';
import 'package:clipshare/l10n/gen/app_localizations_en.dart';
import 'package:clipshare/l10n/l10n.dart';
import 'package:clipshare/l10n/l10n_global.dart';
import 'package:clipshare_ui/clipshare_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

/// 固定任务清单的传输中枢替身，终止与清除操作只记录入参。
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

/// 构造测试任务，路径与分组按需指定。
FileTransferTask _task({
  required String id,
  required FileTransferDirection direction,
  required String fileName,
  FileTransferState state = .transferring,
  int totalSize = 2048,
  int transferredBytes = 0,
  double speed = 0,
  String? groupKey,
}) {
  return FileTransferTask(
    id: id,
    direction: direction,
    devId: direction == .send ? 'dev-send' : 'dev-receive',
    devName: direction == .send ? 'Laptop' : 'Phone',
    fileName: fileName,
    localPath: 'C:/tmp/$fileName',
    totalSize: totalSize,
    fileId: id.hashCode,
    groupKey: groupKey,
    state: state,
    transferredBytes: transferredBytes,
    speed: speed,
  );
}

/// 测试宿主：小屏宽度保证走紧凑布局，主题提供 CTheme token 扩展。
Widget _wrap(FileTransferNotifier notifier) {
  return ProviderScope(
    overrides: [fileTransferProvider.overrideWith(() => notifier)],
    child: MaterialApp(
      theme: CTheme.light(material: const CMaterialConfig(useBlur: false)),
      home: const Scaffold(
        body: SizedBox(
          width: 384,
          height: 679,
          child: FileTransferPage(),
        ),
      ),
    ),
  );
}

void main() {
  setUp(() {
    l10n = AppLocalizationsEn();
  });

  testWidgets('仅保留发送/接收两段，切换分段展示对应方向的任务', (tester) async {
    final notifier = _FakeFileTransferNotifier([
      _task(
        id: 'send-1',
        direction: .send,
        fileName: 'report.zip',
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
    await tester.pumpWidget(_wrap(notifier));
    await tester.pumpAndSettle();

    // 历史段已移除，只剩带计数的发送/接收两段。
    expect(find.byType(CSeg), findsOneWidget);
    expect(find.text(l10n.transferQueueSendTab(1)), findsOneWidget);
    expect(find.text(l10n.transferQueueReceiveTab(1)), findsOneWidget);
    expect(find.byType(TabBar), findsNothing);

    // 默认落在发送向：行内展示文件名与对端方向副行。
    expect(find.text('report.zip'), findsOneWidget);
    expect(find.text(l10n.transferQueueTo('Laptop')), findsOneWidget);
    expect(find.byType(CXferBar), findsOneWidget);
    expect(find.text('photo.png'), findsNothing);

    await tester.tap(find.text(l10n.transferQueueReceiveTab(1)));
    await tester.pumpAndSettle();
    expect(find.text('photo.png'), findsOneWidget);
    expect(find.text(l10n.transferQueueFrom('Phone')), findsOneWidget);
    expect(find.text('report.zip'), findsNothing);
  });

  testWidgets('停止钮终止当前分段对应任务，空分段展示统一空态', (tester) async {
    final notifier = _FakeFileTransferNotifier([
      _task(
        id: 'send-1',
        direction: .send,
        fileName: 'report.zip',
        transferredBytes: 1024,
        speed: 512,
      ),
    ]);
    await tester.pumpWidget(_wrap(notifier));
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.stop_rounded));
    expect(notifier.canceledIds, ['send-1']);

    await tester.tap(find.text(l10n.transferQueueReceiveTab(0)));
    await tester.pumpAndSettle();
    expect(find.text(l10n.noActiveTransfers), findsOneWidget);
  });

  testWidgets('存在失败任务时可清除当前方向的失败项', (tester) async {
    final notifier = _FakeFileTransferNotifier([
      _task(
        id: 'send-failed',
        direction: .send,
        fileName: 'broken.zip',
        state: .error,
      ),
    ]);
    await tester.pumpWidget(_wrap(notifier));
    await tester.pumpAndSettle();

    // 进度条前景/背景各渲染一份文本，失败文案会出现两处。
    expect(find.text(l10n.failed), findsWidgets);
    await tester.tap(find.byIcon(Icons.clear_all_outlined));
    expect(notifier.clearedDirections, [FileTransferDirection.send]);

    // 接收向无失败任务，清除钮不出现。
    await tester.tap(find.text(l10n.transferQueueReceiveTab(0)));
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.clear_all_outlined), findsNothing);
  });

  testWidgets('文件损坏任务展示损坏文案而不是通用失败，且可清除', (tester) async {
    final notifier = _FakeFileTransferNotifier([
      _task(
        id: 'receive-corrupted',
        direction: .receive,
        fileName: 'bad.zip',
        state: .corrupted,
      ),
    ]);
    await tester.pumpWidget(_wrap(notifier));
    await tester.pumpAndSettle();

    await tester.tap(find.text(l10n.transferQueueReceiveTab(1)));
    await tester.pumpAndSettle();
    expect(find.text(l10n.transferCorrupted), findsWidgets);
    expect(find.text(l10n.failed), findsNothing);
    await tester.tap(find.byIcon(Icons.clear_all_outlined));
    expect(notifier.clearedDirections, [FileTransferDirection.receive]);
  });

  testWidgets('同顶层目录的任务折叠为分组行，展开后逐层展示文件', (tester) async {
    final notifier = _FakeFileTransferNotifier([
      _task(
        id: 'send-a',
        direction: .send,
        fileName: 'assets/logo.png',
        groupKey: 'assets',
        transferredBytes: 1024,
      ),
      _task(
        id: 'send-b',
        direction: .send,
        fileName: 'assets/icons/add.svg',
        groupKey: 'assets',
      ),
    ]);
    await tester.pumpWidget(_wrap(notifier));
    await tester.pumpAndSettle();

    // 折叠态只展示顶层目录与聚合进度。
    expect(find.text('assets'), findsOneWidget);
    expect(find.text('logo.png'), findsNothing);

    await tester.tap(find.text('assets'));
    await tester.pumpAndSettle();
    expect(find.text('logo.png'), findsOneWidget);
    expect(find.text('icons'), findsOneWidget);

    // 子文件夹可继续展开。
    await tester.tap(find.text('icons'));
    await tester.pumpAndSettle();
    expect(find.text('add.svg'), findsOneWidget);
  });

  testWidgets('文件夹优先排序：顶层分组在散文件之前，组内子文件夹在同级文件之前', (tester) async {
    final notifier = _FakeFileTransferNotifier([
      // 散文件排在任务列表前面，验证渲染顺序由分组规则决定而非入列顺序。
      _task(
        id: 'send-loose',
        direction: .send,
        fileName: 'loose.txt',
        transferredBytes: 1024,
      ),
      _task(
        id: 'send-a',
        direction: .send,
        fileName: 'assets/logo.png',
        groupKey: 'assets',
        transferredBytes: 1024,
      ),
      _task(
        id: 'send-b',
        direction: .send,
        fileName: 'assets/icons/add.svg',
        groupKey: 'assets',
      ),
    ]);
    await tester.pumpWidget(_wrap(notifier));
    await tester.pumpAndSettle();

    // 顶层：分组行在散文件之前。
    final groupY = tester.getTopLeft(find.text('assets')).dy;
    final looseY = tester.getTopLeft(find.text('loose.txt')).dy;
    expect(groupY, lessThan(looseY));

    // 组内：子文件夹在同级文件之前。
    await tester.tap(find.text('assets'));
    await tester.pumpAndSettle();
    final subFolderY = tester.getTopLeft(find.text('icons')).dy;
    final siblingFileY = tester.getTopLeft(find.text('logo.png')).dy;
    expect(subFolderY, lessThan(siblingFileY));
  });
}
