import 'package:clipshare/core/services/model_resource/enums/model_resource_id.dart';
import 'package:clipshare/core/services/model_resource/model_resource_install.dart';
import 'package:clipshare/core/services/model_resource/model_resource_provider.dart';
import 'package:clipshare/features/segment_words/providers/jieba_segment_service.dart';
import 'package:clipshare/l10n/l10n_global.dart';
import 'package:clipshare/shared/utils/toast.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'jieba_segment_provider.g.dart';

/// 全局唯一的分词服务实例。
///
/// keepAlive 保证 isolate 常驻、词典只加载一次，避免每次打开分词页重复初始化。
@Riverpod(keepAlive: true)
JiebaSegmentService jiebaSegmentService(Ref ref) {
  final service = JiebaSegmentService(
    resourceService: ref.watch(modelResourceServiceProvider),
  );
  ref.onDispose(service.dispose);
  return service;
}

/// 下载 jieba.zip 并解压到分词词典目录。
///
/// 返回的 Future 在下载与解压全部结束（含失败）后完成，调用方可据此刷新安装状态。
/// 安装成功后释放旧分词 worker 并刷新模型资源状态，保证下次分词加载新词典。
Future<void> downloadAndInstallJieba(BuildContext context, WidgetRef ref) async {
  final installed = await downloadAndInstallModelResource(context, ref, ModelResourceId.jieba);
  if (!installed) {
    return;
  }
  ref.read(jiebaSegmentServiceProvider).reset();
  if (!context.mounted) {
    return;
  }
  final _ = await ref.refresh(modelResourceStatusProvider(ModelResourceId.jieba).future);
  if (context.mounted) {
    toast.success(context, l10n.jiebaFileInstallSuccess);
  }
}
