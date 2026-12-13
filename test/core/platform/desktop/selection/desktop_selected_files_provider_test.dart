import 'dart:io';

import 'package:clipshare/core/platform/desktop/selection/desktop_selected_files_provider.dart';
import 'package:clipshare/shared/models/drop/external_file_entry.dart';
import 'package:clipshare/shared/models/drop/external_files_event.dart';
import 'package:clipshare_clipboard_listener/clipboard_manager.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const channel = MethodChannel(kChannelName);
  final messenger = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

  tearDown(() {
    messenger.setMockMethodCallHandler(channel, null);
  });

  test('读取桌面选区保留文件与文件夹，过滤空路径和不存在的路径', () async {
    final tempDir = await Directory.systemTemp.createTemp('desktop_selected_files_test');
    addTearDown(() => tempDir.delete(recursive: true));
    final separator = Platform.pathSeparator;
    final file = File('${tempDir.path}${separator}report.txt');
    await file.writeAsString('hello');
    final folder = Directory('${tempDir.path}${separator}album');
    await folder.create();
    final missing = '${tempDir.path}${separator}missing.txt';

    messenger.setMockMethodCallHandler(channel, (call) async {
      if (call.method != kGetSelectedFiles) {
        return null;
      }
      return {
        'succeed': true,
        'list': '${file.path};${folder.path};;$missing;',
      };
    });

    final container = ProviderContainer();
    addTearDown(container.dispose);
    final entries = await container.read(desktopSelectedFilesProvider.notifier).readSelectedEntries();

    expect(entries.map((entry) => entry.path), [file.path, folder.path]);
  });

  test('选区读取失败时返回空列表', () async {
    messenger.setMockMethodCallHandler(channel, (call) async {
      if (call.method != kGetSelectedFiles) {
        return null;
      }
      return {'succeed': false, 'list': ''};
    });

    final container = ProviderContainer();
    addTearDown(container.dispose);
    final entries = await container.read(desktopSelectedFilesProvider.notifier).readSelectedEntries();

    expect(entries, isEmpty);
  });

  test('派发选区事件标记为桌面热键来源，空集合不派发', () async {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    final notifier = container.read(desktopSelectedFilesProvider.notifier);
    final events = <ExternalFilesEvent>[];
    final subscription = notifier.events.listen(events.add);
    addTearDown(subscription.cancel);

    notifier.emitSelectedEntries([]);
    notifier.emitSelectedEntries([const ExternalFileEntry(path: r'C:\tmp\a.txt')]);
    await Future<void>.delayed(Duration.zero);

    expect(events, hasLength(1));
    expect(events.first.source, ExternalFileSource.desktopHotkey);
    expect(events.first.files.single.path, r'C:\tmp\a.txt');
  });
}
