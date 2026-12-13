import 'dart:io';

import 'package:clipshare/core/platform/desktop/selection/desktop_selected_files_provider.dart';
import 'package:clipshare/features/file_transfer/providers/external_file_entry_provider.dart';
import 'package:clipshare/features/file_transfer/providers/send_compose_provider.dart';
import 'package:clipshare/shared/models/drop/external_file_entry.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

/// 等待事件消费侧的异步解析与入列完成。
Future<void> _waitForPendingFiles(ProviderContainer container, int expectedCount) async {
  for (var i = 0; i < 50; i++) {
    if (container.read(sendComposeProvider).files.length >= expectedCount) {
      return;
    }
    await Future<void>.delayed(const Duration(milliseconds: 10));
  }
}

void main() {
  test('桌面热键选区事件解析入列但不打开首页遮罩', () async {
    final tempDir = await Directory.systemTemp.createTemp('external_file_entry_desktop_test');
    addTearDown(() => tempDir.delete(recursive: true));
    final separator = Platform.pathSeparator;
    final file = File('${tempDir.path}${separator}report.txt');
    await file.writeAsString('hello');
    final folder = Directory('${tempDir.path}${separator}album');
    await folder.create();

    final container = ProviderContainer();
    addTearDown(container.dispose);
    // 激活消费侧并等待事件流订阅建立
    container.read(externalFileEntryProvider);
    await Future<void>.delayed(Duration.zero);

    container.read(desktopSelectedFilesProvider.notifier).emitSelectedEntries([
      ExternalFileEntry(path: file.path),
      ExternalFileEntry(path: folder.path),
    ]);
    await _waitForPendingFiles(container, 2);

    final compose = container.read(sendComposeProvider);
    expect(compose.files.map((item) => item.filePath), [file.path, folder.path]);
    expect(compose.files.last.isDirectory, isTrue);
    expect(compose.overlayVisible, isFalse);
  });
}
