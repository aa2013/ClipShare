import 'dart:async';
import 'dart:io';

import 'package:clipshare/core/constants/app_constants.dart';
import 'package:clipshare/core/constants/platform_constants.dart';
import 'package:clipshare/core/services/model_resource/enums/model_resource_id.dart';
import 'package:clipshare/core/services/model_resource/model_resource_provider.dart';
import 'package:clipshare/core/settings/app_paths/app_paths_provider.dart';
import 'package:clipshare/l10n/l10n.dart';
import 'package:clipshare/shared/utils/dialog.dart';
import 'package:clipshare/shared/utils/file_util.dart';
import 'package:clipshare/shared/utils/log.dart';
import 'package:clipshare/shared/utils/toast.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as path;

const _tag = 'ModelResourceInstall';

/// 下载模型资源压缩包并解压到该资源的目录。
///
/// 返回的 Future 在下载与解压全部结束（含失败）后完成，返回是否安装成功。
/// 安装成功只负责落盘，调用方需重置已加载的服务并刷新安装状态。
Future<bool> downloadAndInstallModelResource(
  BuildContext context,
  WidgetRef ref,
  ModelResourceId resource,
) async {
  final url = resource.downloadUrl;
  if (url == null) {
    return false;
  }
  final appPaths = await ref.read(appPathsProvider.future);
  final resourceService = ref.read(modelResourceServiceProvider);
  final fileName = '${resource.dirName}.zip';
  final downDir = isAndroid
      ? path.join(androidDownloadPath, 'ClipShare')
      : path.join(appPaths.documentsPath, 'temp');
  final downPath = path.join(downDir, fileName);
  await File(downPath).parent.create(recursive: true);
  if (!context.mounted) {
    return false;
  }
  // 下载弹窗自行管理生命周期，用 completer 把结束信号交还给调用方。
  final completed = Completer<bool>();
  dialogManager.downloading(
    context,
    url: url,
    filePath: downPath,
    content: Text(fileName),
    onFinished: (success) async {
      try {
        if (!success) {
          if (context.mounted) {
            toast.error(context, l10n.downloadFailed);
          }
          return;
        }
        final dirPath = await resourceService.resolveDirPath(resource);
        await FileUtil.extractZipFile(File(downPath), Directory(dirPath));
        await File(downPath).delete();
        if (!completed.isCompleted) {
          completed.complete(true);
        }
      } catch (err, stack) {
        logger.error(_tag, err, stack);
        if (context.mounted) {
          toast.error(context, l10n.importFailed);
        }
      } finally {
        if (!completed.isCompleted) {
          completed.complete(false);
        }
      }
    },
    onError: (error, stack) {
      logger.error(_tag, error, stack);
      if (!completed.isCompleted) {
        completed.complete(false);
      }
    },
    onCancel: () {
      if (!completed.isCompleted) {
        completed.complete(false);
      }
    },
  );
  return completed.future;
}
