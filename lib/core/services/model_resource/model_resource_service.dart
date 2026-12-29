import 'dart:io';

import 'package:clipshare/core/services/model_resource/enums/model_resource_id.dart';
import 'package:clipshare/core/services/model_resource/models/model_resource_status.dart';
import 'package:clipshare/shared/extensions/string_extension.dart';
import 'package:clipshare/shared/utils/log.dart';
import 'package:file_picker/file_picker.dart';

/// 模型资源服务：统一解析外部模型资源的存放目录并检查必需文件。
///
/// 目录规则由 [loadRootPath] 提供，资源文件放在 `<根目录>/<资源子目录>` 下。
class ModelResourceService {
  static const tag = 'ModelResourceService';

  /// 模型资源根目录加载回调；目录规则见 `resolveModelRootPath`。
  final Future<String> Function() _loadRootPath;

  ModelResourceService({
    required this._loadRootPath,
  });

  /// 解析指定资源的存放目录。
  Future<String> resolveDirPath(ModelResourceId resource) async {
    final rootPath = await _loadRootPath();
    return '$rootPath/${resource.dirName}'.normalizePath;
  }

  /// 检查资源目录下各必需文件的存在性与大小。
  Future<ModelResourceStatus> checkStatus(ModelResourceId resource) async {
    final dirPath = await resolveDirPath(resource);
    final files = <ModelResourceFileStatus>[];
    for (final name in resource.requiredFiles) {
      final file = File('$dirPath/$name'.normalizePath);
      final exists = await file.exists();
      final size = exists ? await file.length() : 0;
      files.add(ModelResourceFileStatus(name: name, exists: exists, size: size));
    }
    return ModelResourceStatus(resource: resource, dirPath: dirPath, files: files);
  }

  /// 删除资源目录下的必需文件；仅清理已声明的资源文件，不删除目录本身。
  ///
  /// 返回是否全部删除成功。
  Future<bool> removeFiles(ModelResourceId resource) async {
    final status = await checkStatus(resource);
    var success = true;
    for (final file in status.files) {
      if (!file.exists) {
        continue;
      }
      try {
        await File('${status.dirPath}/${file.name}'.normalizePath).delete();
      } catch (err, stack) {
        logger.error(tag, err, stack);
        success = false;
      }
    }
    return success;
  }

  /// 将用户选择的文件导入资源目录；仅接受资源必需文件，其他文件跳过。
  ///
  /// 按文件名（不含目录）匹配，通过 `xFile.saveTo` 落盘，兼容桌面本地路径与
  /// Android content URI。返回成功导入的文件数量。
  Future<int> importFiles(ModelResourceId resource, List<PlatformFile> pickedFiles) async {
    final dirPath = await resolveDirPath(resource);
    await Directory(dirPath).create(recursive: true);
    final requiredNames = resource.requiredFiles.toSet();
    var imported = 0;
    for (final picked in pickedFiles) {
      final name = picked.name;
      if (!requiredNames.contains(name)) {
        continue;
      }
      await picked.xFile.saveTo('$dirPath/$name'.normalizePath);
      imported++;
    }
    return imported;
  }
}
