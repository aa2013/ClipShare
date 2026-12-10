import 'dart:async';

import 'package:clipshare/l10n/gen/app_localizations_en.dart';
import 'package:clipshare/l10n/l10n_global.dart';
import 'package:clipshare/shared/widgets/file_browser.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  setUp(() {
    l10n = AppLocalizationsEn();
  });

  /// 存储路径空间的浏览器：列表项返回相对 baseDir 的公开路径，浏览器自身负责补前导 `/`。
  Widget buildBrowser({
    required String initialPath,
    required FutureOr<List<FileItem>> Function(String path) onLoadFiles,
    void Function(FileItem file)? onFileClicked,
  }) {
    return MaterialApp(
      home: Scaffold(
        body: FileBrowser(
          initialPath: initialPath,
          shouldShowUpLevel: (path) => path != '/',
          onLoadFiles: onLoadFiles,
          onFileClicked: onFileClicked,
        ),
      ),
    );
  }

  testWidgets('目录下钻与上钻始终使用以 / 开头的公开路径', (tester) async {
    final loadedPaths = <String>[];
    await tester.pumpWidget(
      buildBrowser(
        initialPath: '/backup',
        onLoadFiles: (path) async {
          loadedPaths.add(path);
          if (path != '/backup') {
            return const <FileItem>[];
          }
          return [
            FileItem(name: '2026', isDirectory: true, fullPath: 'backup/2026/'),
            FileItem(name: 'a.zip', isDirectory: false, fullPath: 'backup/a.zip'),
          ];
        },
      ),
    );
    await tester.pumpAndSettle();
    expect(loadedPaths, <String>['/backup']);

    await tester.tap(find.text('2026'));
    await tester.pumpAndSettle();
    expect(loadedPaths.last, '/backup/2026');

    await tester.tap(find.text('..'));
    await tester.pumpAndSettle();
    expect(loadedPaths.last, '/backup');
  });

  testWidgets('选中文件时回调拿到列表返回的公开路径', (tester) async {
    FileItem? clicked;
    await tester.pumpWidget(
      buildBrowser(
        initialPath: '/backup',
        onLoadFiles: (path) async => [
          FileItem(name: 'a.zip', isDirectory: false, fullPath: 'backup/a.zip'),
        ],
        onFileClicked: (file) => clicked = file,
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('a.zip'));
    await tester.pumpAndSettle();

    expect(clicked?.fullPath, 'backup/a.zip');
  });
}
