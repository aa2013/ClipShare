import 'package:clipshare/core/constants/app_constants.dart';
import 'package:clipshare/core/settings/app_paths/image_save_path.dart';
import 'package:clipshare/shared/extensions/string_extension.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('isAndroidPrivatePath', () {
    test('应用私有目录及其子目录判定为私有', () {
      expect(isAndroidPrivatePath(androidDataPath), isTrue);
      expect(isAndroidPrivatePath('$androidDataPath/top.coclyun.clipshare/files'), isTrue);
    });

    test('公共目录与前缀相似路径不算私有', () {
      expect(isAndroidPrivatePath('$androidRootStoragePath/Pictures'), isFalse);
      expect(isAndroidPrivatePath('$androidRootStoragePath/Download/$appName'), isFalse);
      expect(isAndroidPrivatePath('${androidDataPath}2/top.coclyun.clipshare'), isFalse);
    });
  });

  group('resolveManualImageSavePath', () {
    const fileName = 'image.png';
    final albumDir = '$androidPicturesPath/$appName'.unixPath;

    test('配置的图片目录为私有路径时回退到公共相册目录', () {
      final path = resolveManualImageSavePath(
        imageStorePath: '$androidDataPath/top.coclyun.clipshare/files/pictures',
        fileName: fileName,
      );
      expect(path.unixPath, '$albumDir/$fileName');
    });

    test('配置的图片目录为公共路径时按配置落盘', () {
      const custom = '$androidRootStoragePath/ClipShareImages';
      final path = resolveManualImageSavePath(
        imageStorePath: custom,
        fileName: fileName,
      );
      expect(path.unixPath, '$custom/$fileName');
    });
  });
}
