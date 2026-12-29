import 'package:clipshare/core/constants/url_constants.dart';
import 'package:clipshare/l10n/l10n.dart';

/// 本地模型资源标识。
///
/// 每个值描述一个功能依赖的外部文件集合：存放子目录、必需文件与下载来源，
/// 由模型资源服务统一解析目录与检查安装状态。
enum ModelResourceId {
  jieba(
    dirName: 'jieba',
    requiredFiles: ['dict.txt', 'prob_emit.txt'],
    downloadUrl: jiebaDownloadUrl,
    manualDownloadUrl: jiebaGithubUrl,
  );

  /// 资源在模型根目录下的子目录名。
  final String dirName;

  /// 资源完整可用所需的必需文件；缺任意一个都视为未安装。
  final List<String> requiredFiles;

  /// 应用内一键下载安装的压缩包地址；为空表示不提供。
  final String? downloadUrl;

  /// 手动下载说明页地址；为空表示不提供。
  final String? manualDownloadUrl;

  const ModelResourceId({
    required this.dirName,
    required this.requiredFiles,
    this.downloadUrl,
    this.manualDownloadUrl,
  });

  /// 资源展示名称。
  String get title => switch (this) {
    .jieba => l10n.modelResourceJiebaTitle,
  };

  /// 资源用途说明。
  String get description => switch (this) {
    .jieba => l10n.modelResourceJiebaDescription,
  };
}
