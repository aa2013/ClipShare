import 'package:clipshare/core/database/app_database.dart';
import 'package:clipshare/core/database/app_database_provider.dart';
import 'package:clipshare/core/settings/app_paths/app_paths.dart';
import 'package:clipshare/core/settings/app_paths/app_paths_provider.dart';
import 'package:clipshare/features/settings/utils/store_path_config.dart';
import 'package:clipshare/shared/enums/config_key.dart';
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

/// 构造测试用路径集合，除被测字段外给固定值。
AppPaths _buildPaths({
  required String imageStorePath,
  required String rootStorePath,
  required bool imageCustomized,
  required bool fileCustomized,
}) {
  return AppPaths(
    androidPrivateDocumentPath: '/private/documents',
    androidPrivatePicturesPath: '/private/pictures',
    documentsPath: '/documents',
    rootStorePath: rootStorePath,
    imageStorePath: imageStorePath,
    imageStorePathCustomized: imageCustomized,
    fileStorePathCustomized: fileCustomized,
    databasePath: '/database/app.db',
    luaLibDirPath: '/lua',
    cachePath: '/cache',
    logsDirPath: '/logs',
    updateDownloadFileDirPath: '/update',
  );
}

void main() {
  late AppDatabase database;
  late ProviderContainer container;
  late int appPathsBuildCount;

  setUp(() async {
    database = AppDatabase(NativeDatabase.memory());
    appPathsBuildCount = 0;
    container = ProviderContainer(
      overrides: [
        appDbProvider.overrideWith((ref) async => database),
        // 真实实现依赖 path_provider 等平台能力，这里保持"路径来自数据库配置"的语义，
        // 以便断言写库后是否触发了重建。
        appPathsProvider.overrideWith((ref) async {
          appPathsBuildCount++;
          final db = await ref.watch(appDbProvider.future);
          final imageStorePath = await db.configDao.getConfigByKey(
            ConfigKey.imageStorePath,
            '',
          );
          final rootStorePath = await db.configDao.getConfigByKey(
            ConfigKey.fileStorePath,
            '',
          );
          return _buildPaths(
            imageStorePath: imageStorePath.isEmpty ? '/private/pictures' : imageStorePath,
            rootStorePath: rootStorePath.isEmpty ? '/default-root' : rootStorePath,
            imageCustomized: imageStorePath.isNotEmpty,
            fileCustomized: rootStorePath.isNotEmpty,
          );
        }),
      ],
    );
    await container.read(appDbProvider.future);
    await container.read(appPathsProvider.future);
  });

  tearDown(() async {
    container.dispose();
    await database.close();
  });

  testWidgets('写入图片/文件存储路径后 appPaths 立即重建并携带新值', (tester) async {
    late WidgetRef widgetRef;
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          home: Consumer(
            builder: (context, ref, child) {
              widgetRef = ref;
              return const SizedBox();
            },
          ),
        ),
      ),
    );
    final configDao = container.read(appDbProvider).requireValue.configDao;
    expect(appPathsBuildCount, 1);

    const imagePath = '/storage/emulated/0/ClipShareImages';
    await tester.runAsync(
      () => saveStorePath(widgetRef, configDao, ConfigKey.imageStorePath, imagePath),
    );
    expect(appPathsBuildCount, 2);
    expect(
      container.read(appPathsProvider).requireValue.imageStorePath,
      imagePath,
    );
    final savedImagePath = await tester.runAsync(
      () => configDao.getConfigByKey(ConfigKey.imageStorePath, ''),
    );
    expect(savedImagePath, imagePath);

    const rootPath = '/storage/emulated/0/ClipShareFiles';
    await tester.runAsync(
      () => saveStorePath(widgetRef, configDao, ConfigKey.fileStorePath, rootPath),
    );
    expect(appPathsBuildCount, 3);
    expect(
      container.read(appPathsProvider).requireValue.rootStorePath,
      rootPath,
    );
    final savedRootPath = await tester.runAsync(
      () => configDao.getConfigByKey(ConfigKey.fileStorePath, ''),
    );
    expect(savedRootPath, rootPath);
  });

  testWidgets('恢复默认：写入未配置值后 appPaths 回退默认目录并清除自定义标记', (tester) async {
    late WidgetRef widgetRef;
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          home: Consumer(
            builder: (context, ref, child) {
              widgetRef = ref;
              return const SizedBox();
            },
          ),
        ),
      ),
    );
    final configDao = container.read(appDbProvider).requireValue.configDao;
    await tester.runAsync(
      () => saveStorePath(widgetRef, configDao, ConfigKey.imageStorePath, '/storage/emulated/0/Custom'),
    );
    await tester.runAsync(
      () => saveStorePath(widgetRef, configDao, ConfigKey.fileStorePath, '/storage/emulated/0/CustomRoot'),
    );
    expect(container.read(appPathsProvider).requireValue.imageStorePathCustomized, isTrue);
    expect(container.read(appPathsProvider).requireValue.fileStorePathCustomized, isTrue);

    await tester.runAsync(
      () => saveStorePath(widgetRef, configDao, ConfigKey.imageStorePath, unsetStorePath),
    );
    await tester.runAsync(
      () => saveStorePath(widgetRef, configDao, ConfigKey.fileStorePath, unsetStorePath),
    );
    final appPaths = container.read(appPathsProvider).requireValue;
    expect(appPaths.imageStorePath, '/private/pictures');
    expect(appPaths.imageStorePathCustomized, isFalse);
    expect(appPaths.rootStorePath, '/default-root');
    expect(appPaths.fileStorePathCustomized, isFalse);
  });
}
