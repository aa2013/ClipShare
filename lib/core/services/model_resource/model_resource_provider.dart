import 'dart:io';

import 'package:clipshare/core/constants/platform_constants.dart';
import 'package:clipshare/core/services/model_resource/enums/model_resource_id.dart';
import 'package:clipshare/core/services/model_resource/model_resource_service.dart';
import 'package:clipshare/core/services/model_resource/models/model_resource_status.dart';
import 'package:clipshare/core/services/model_resource/utils/model_root_path.dart';
import 'package:clipshare/core/settings/app_paths/app_paths_provider.dart';
import 'package:clipshare/shared/utils/file_util.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'model_resource_provider.g.dart';

/// 全局唯一的模型资源服务实例。
@Riverpod(keepAlive: true)
ModelResourceService modelResourceService(Ref ref) {
  return ModelResourceService(
    loadRootPath: () => _resolveRootPath(ref),
  );
}

/// 解析模型资源根目录：Windows 可写可执行文件目录优先（便携），否则取文档目录。
///
/// 可写探测只在 Windows 执行，避免其他平台产生无意义的临时文件。
Future<String> _resolveRootPath(Ref ref) async {
  final appPaths = await ref.read(appPathsProvider.future);
  final documentsPath = appPaths.documentsPath;
  if (!isWindows) {
    return documentsPath;
  }
  final executableDir = Directory(Platform.resolvedExecutable).parent.path;
  return resolveModelRootPath(
    windows: isWindows,
    executableDir: executableDir,
    executableWritable: FileUtil.testWriteable(executableDir),
    documentsPath: documentsPath,
  );
}

/// 指定模型资源的当前安装状态。
@riverpod
Future<ModelResourceStatus> modelResourceStatus(Ref ref, ModelResourceId resource) {
  final service = ref.watch(modelResourceServiceProvider);
  return service.checkStatus(resource);
}
