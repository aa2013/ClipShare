import 'dart:io';

import 'package:clipshare/core/settings/app_paths/app_paths.dart';
import 'package:clipshare/core/settings/app_paths/app_paths_provider.dart';
import 'package:clipshare/features/logs/pages/log_detail_page.dart';
import 'package:clipshare/features/logs/widgets/log_list_view.dart';
import 'package:clipshare/l10n/gen/app_localizations_en.dart';
import 'package:clipshare/l10n/l10n_global.dart';
import 'package:clipshare/l10n/l10n_provider.dart';
import 'package:clipshare/shared/widgets/base/sub_page_scope.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

/// 构造仅暴露日志目录的测试路径集合。
AppPaths _buildPaths(String logsDirPath) {
  return AppPaths(
    androidPrivateDocumentPath: '/private/documents',
    androidPrivatePicturesPath: '/private/pictures',
    documentsPath: '/documents',
    rootStorePath: '/root',
    imageStorePath: '/images',
    databasePath: '/database/app.db',
    luaLibDirPath: '/lua',
    cachePath: '/cache',
    logsDirPath: logsDirPath,
    updateDownloadFileDirPath: '/update',
  );
}

void main() {
  late Directory tempDir;
  late File logFile;
  late ProviderContainer container;

  setUp(() async {
    l10n = AppLocalizationsEn();
    tempDir = await Directory.systemTemp.createTemp('clipshare-log-subpage-');
    logFile = File('${tempDir.path}/2026-01-01.log');
    await logFile.writeAsString('line1\nline2\n');
    container = ProviderContainer(
      overrides: [
        appLocalizationsProvider.overrideWithValue(AppLocalizationsEn()),
        appPathsProvider.overrideWith((ref) async => _buildPaths(tempDir.path)),
      ],
    );
    await container.read(appPathsProvider.future);
  });

  tearDown(() async {
    container.dispose();
    await tempDir.delete(recursive: true);
  });

  /// 带二级页作用域的日志列表，通过回调收集打开的二级页实例。
  Future<List<Widget>> pumpLogList(WidgetTester tester) async {
    final opened = <Widget>[];
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          home: Scaffold(
            body: SubPageScope(
              controller: SubPageController(
                open: opened.add,
                pop: () {},
              ),
              child: const LogListView(),
            ),
          ),
        ),
      ),
    );
    // logsProvider 异步扫描日志目录：Loading 动画会让 pumpAndSettle 永不结束，改为真实等待后单帧推进。
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 100)));
    await tester.pump();
    return opened;
  }

  testWidgets('设置二级页作用域内点击日志条目打开内嵌日志详情二级页', (tester) async {
    final opened = await pumpLogList(tester);
    expect(find.text(logFile.uri.pathSegments.last), findsOneWidget);

    await tester.tap(find.text(logFile.uri.pathSegments.last));
    await tester.pump();

    expect(opened, hasLength(1));
    expect((opened.single as LogDetailPage).embedded, isTrue);
  });
}
