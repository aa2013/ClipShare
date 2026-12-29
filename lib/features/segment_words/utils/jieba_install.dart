import 'dart:async';
import 'dart:io';

import 'package:clipshare/core/constants/app_constants.dart';
import 'package:clipshare/core/constants/platform_constants.dart';
import 'package:clipshare/core/constants/url_constants.dart';
import 'package:clipshare/core/services/model_resource/enums/model_resource_id.dart';
import 'package:clipshare/core/services/model_resource/model_resource_provider.dart';
import 'package:clipshare/core/settings/app_paths/app_paths_provider.dart';
import 'package:clipshare/features/segment_words/providers/jieba_segment_provider.dart';
import 'package:clipshare/l10n/l10n.dart';
import 'package:clipshare/shared/utils/dialog.dart';
import 'package:clipshare/shared/utils/file_util.dart';
import 'package:clipshare/shared/utils/log.dart';
import 'package:clipshare/shared/utils/toast.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

const _tag = 'JiebaInstall';

/// 下载 jieba.zip 并解压到分词词典目录。
///
/// 返回的 Future 在下载与解压全部结束（含失败）后完成，调用方可据此刷新安装状态。
/// 安装成功后释放旧分词 worker 并刷新模型资源状态，保证下次分词加载新词典。
Future<void> downloadAndInstallJieba(BuildContext context, WidgetRef ref) async {
  final appPaths = await ref.read(appPathsProvider.future);
  final service = ref.read(jiebaSegmentServiceProvider);
  final resourceService = ref.read(modelResourceServiceProvider);
  const fileName = 'jieba.zip';
  final downPath = isAndroid
      ? '$androidDownloadPath/ClipShare/$fileName'
      : '${appPaths.documentsPath}/temp/$fileName';
  if (!context.mounted) {
    return;
  }
  // 下载弹窗自行管理生命周期，用 completer 把结束信号交还给调用方。
  final completed = Completer<void>();
  dialogManager.downloading(
    context,
    url: jiebaDownloadUrl,
    filePath: downPath,
    content: const Text(fileName),
    onFinished: (success) async {
      try {
        if (!success) {
          if (context.mounted) {
            toast.error(context, l10n.downloadFailed);
          }
          return;
        }
        final dirPath = await resourceService.resolveDirPath(ModelResourceId.jieba);
        await FileUtil.extractZipFile(File(downPath), Directory(dirPath));
        service.reset();
        if (!context.mounted) {
          return;
        }
        final _ = await ref.refresh(modelResourceStatusProvider(ModelResourceId.jieba).future);
        if (context.mounted) {
          toast.success(context, l10n.jiebaFileInstallSuccess);
        }
        await File(downPath).delete();
      } catch (err, stack) {
        logger.error(_tag, err, stack);
        if (context.mounted) {
          toast.error(context, l10n.importFailed);
        }
      } finally {
        if (!completed.isCompleted) {
          completed.complete();
        }
      }
    },
    onError: (error, stack) {
      logger.error(_tag, error, stack);
      if (!completed.isCompleted) {
        completed.complete();
      }
    },
    onCancel: () {
      if (!completed.isCompleted) {
        completed.complete();
      }
    },
  );
  await completed.future;
}
