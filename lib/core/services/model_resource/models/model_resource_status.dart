import 'package:clipshare/core/services/model_resource/enums/model_resource_id.dart';

/// 单个必需文件的检查结果。
class ModelResourceFileStatus {
  /// 文件名（不含目录）。
  final String name;

  /// 文件是否存在。
  final bool exists;

  /// 文件字节数；不存在时为 0。
  final int size;

  const ModelResourceFileStatus({
    required this.name,
    required this.exists,
    required this.size,
  });
}

/// 模型资源检查结果。
class ModelResourceStatus {
  /// 对应的资源标识。
  final ModelResourceId resource;

  /// 资源目录绝对路径。
  final String dirPath;

  /// 各必需文件的检查结果。
  final List<ModelResourceFileStatus> files;

  /// 全部必需文件均存在时视为已安装。
  bool get installed => files.every((file) => file.exists);

  /// 资源目录下必需文件的总占用字节数。
  int get totalSize => files.fold(0, (sum, file) => sum + file.size);

  const ModelResourceStatus({
    required this.resource,
    required this.dirPath,
    required this.files,
  });
}
