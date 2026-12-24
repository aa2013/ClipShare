import 'dart:io';

import 'package:clipshare/shared/utils/log.dart';

/// 清理桌面端更新下载目录残留；目录不存在时直接返回，删除失败只记录日志。
Future<void> clearUpdateDownloadDir(String dirPath) async {
  final updateDir = Directory(dirPath);
  try {
    if (await updateDir.exists()) {
      await updateDir.delete(recursive: true);
    }
  } catch (err, stack) {
    logger.error('appStartup', err, stack);
  }
}
