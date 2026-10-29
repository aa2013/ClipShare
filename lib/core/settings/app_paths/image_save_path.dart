import 'package:clipshare/core/constants/app_constants.dart';
import 'package:clipshare/shared/extensions/string_extension.dart';

/// 判断路径是否位于 Android 应用私有数据目录（`Android/data`）下。
///
/// 该目录内的文件对系统相册与部分 ROM 的文件管理器不可见，
/// 只有落在公共目录（如 `Pictures`、`Download`）才会被系统索引。
bool isAndroidPrivatePath(String path) {
  final normalized = path.unixPath;
  return normalized == androidDataPath || normalized.startsWith('$androidDataPath/');
}

/// 手动"保存到本机"的目标路径。
///
/// 目标优先使用配置的图片存储目录；若该目录仍位于应用私有路径下，
/// 用户与系统相册都看不到保存结果，因此回退到公共相册目录。
String resolveManualImageSavePath({
  required String imageStorePath,
  required String fileName,
}) {
  if (isAndroidPrivatePath(imageStorePath)) {
    return '$androidPicturesPath/$appName/$fileName'.normalizePath;
  }
  return '$imageStorePath/$fileName'.normalizePath;
}
