import 'dart:io';
import 'dart:typed_data';

import 'package:clipshare/shared/extensions/string_extension.dart';
import 'package:clipshare/shared/models/exception_info.dart';
import 'package:clipshare/shared/models/storage/storage_item.dart';
import 'package:clipshare/shared/utils/log.dart';
import 'package:clipshare/shared/utils/parallerl_task.dart';

/// 存储操作进度回调函数类型
/// [count] 表示当前已处理的量（已传输的字节数）
/// [total] 表示需要处理的总量（文件总字节数）
typedef StorageProgressFunc = void Function(int count, int total);

/// 把存储对象的文件名接到本地目录下，得到下载落地的本地文件路径。
///
/// 这里不能用 [StorageClient.normalizeStoragePath]：它面向存储路径，
/// 会去掉本地绝对路径开头的 `/`，导致文件被写到相对位置。
String joinLocalDownloadPath(String localDir, String storagePath) {
  final fileName = storagePath.split('/').last;
  final normalizedLocalDir = localDir.replaceFirst(RegExp(r'[\\/]+$'), '');
  return '$normalizedLocalDir${Platform.pathSeparator}$fileName';
}

/// 把存储对象名转为展示/本地文件用的明文。
///
/// WebDAV 的 href 是百分号编码，直接展示会得到 `%E5%8F%91%E7%A5%A8` 这类名字；
/// 对象存储的 key 取自 XML 原文，无需解码。逐段解码以兼容"编码目录 + 明文文件"的混合输入，
/// 无法解码（含非法百分号序列）的段保留原样。
String decodeStorageName(String name) {
  return name.split('/').map(_decodeSegment).join('/');
}

/// 解码单个路径段；非法或非 UTF-8 的百分号序列原样返回。
String _decodeSegment(String segment) {
  try {
    return Uri.decodeFull(segment);
  } on ArgumentError {
    return segment;
  } on FormatException {
    return segment;
  }
}

/// 存储客户端抽象基类，定义了对不同存储后端（如 WebDAV, 对象存储）进行操作的通用接口
///
/// 具体实现只需要提供单级目录创建能力，逐级建目录策略由基类统一处理，
///
/// 路径约定：
/// - 入参 [path] 是**明文**的公开路径（相对 baseDir，可含中文/空格，允许带开头的 `/`
///   表示存储根）；服务端需要的转义编码由各实现自行完成。
/// - 出参 `StorageItem.path` 同样为明文，不带开头的 `/`，可直接回灌给 [list] / [downloadFile] 等方法。
abstract class StorageClient {

  /// 底层存储客户端（WebDAV/S3/OSS）累计调用次数，进程内全局统计。
  static int _clientInvokeCount = 0;

  /// 记录一次底层存储客户端调用，并打印累计调用次数。
  ///
  /// [op] - 操作名称（与 StorageClient 方法名一致，如 createFile/list/downloadFile）
  /// [path] - 本次操作涉及的路径（可为空，为空时不输出）
  static void recordClientInvoke(String op, {String path = ''}) {
    _clientInvokeCount += 1;
    final pathInfo = path.isEmpty ? '' : ', path=$path';
    logger.info('StorageClient', 'Storage client invoke count: $_clientInvokeCount, op=$op$pathInfo');
  }

  /// 测试连接
  Future<ExceptionInfo?> testConnect();

  /// 列出指定路径下的内容
  ///
  /// [path] - 要列出的目录路径（默认为根目录）
  /// [recursive] - 是否递归列出子目录内容（默认为false）
  Future<List<StorageItem>> list({String path = '', bool recursive = false});

  /// 检查指定路径是否为目录
  Future<bool> isDirectory(String path);

  /// 创建目录
  ///
  /// 会根据当前配置决定是直接创建目标目录，还是按层级逐级创建父目录。
  Future<bool> createDirectory(String path);

  /// 统一拼装存储错误日志的关键上下文，避免各个客户端重复手写格式。
  String formatStorageErrorDetails(String op, Map<String, Object?> details) {
    final parts = <String>['op=$op'];
    for (final entry in details.entries) {
      final value = entry.value;
      if (value == null) {
        continue;
      }
      parts.add('${entry.key}=$value');
    }
    return parts.join(', ');
  }

  /// 子类内部使用：去掉路径开头的 `/`，用于把公开路径转换为对象存储 key。
  String removePathPrefix(String path) {
    return path.replaceFirst(RegExp(r'^/+'), '');
  }

  /// 子类内部使用：去掉路径结尾的 `/`，避免文件路径误带目录后缀。
  String removePathSuffix(String path) {
    return path.replaceFirst(RegExp(r'/+$'), '');
  }

  /// 子类内部使用：保证目录路径以 `/` 结尾。
  String ensureDirectoryPathSuffix(String path) {
    if (path.isEmpty || path.endsWith(unixDirSeparate)) {
      return path;
    }
    return '$path$unixDirSeparate';
  }

  /// 子类内部使用：统一归一化公开路径或对象存储 key。
  ///
  /// 这里会统一 Windows/Unix 分隔符、折叠重复 `/`、移除开头 `/`。
  /// 对象存储实现依赖该方法避免 baseDir 与业务路径拼接出 `//`。
  String normalizeStoragePath(String path, {bool keepTrailingSlash = false}) {
    var normalizedPath = path.unixPath.replaceAll(RegExp(r'/+'), '/');
    normalizedPath = removePathPrefix(normalizedPath);
    if (!keepTrailingSlash) {
      normalizedPath = removePathSuffix(normalizedPath);
    }
    return normalizedPath;
  }

  /// 子类内部使用：统一归一化对象存储 baseDir，并在非空时补齐尾部 `/`。
  String normalizeStorageBaseDir(String baseDir) {
    final normalizedBaseDir = normalizeStoragePath(baseDir);
    if (normalizedBaseDir.isEmpty) {
      return '';
    }
    return ensureDirectoryPathSuffix(normalizedBaseDir);
  }

  /// 子类内部使用：将公开业务路径转换成带 baseDir 的对象存储 key。
  String buildObjectStorageKey(
    String path, {
    required String baseDir,
    bool isDirectory = false,
  }) {
    final normalizedPath = normalizeStoragePath(path);
    var objectKey = '$baseDir$normalizedPath';
    objectKey = normalizeStoragePath(objectKey, keepTrailingSlash: isDirectory);
    if (isDirectory) {
      objectKey = ensureDirectoryPathSuffix(objectKey);
    }
    return objectKey;
  }

  /// 子类内部使用：将对象存储返回的 key 转回公开业务路径。
  String publicPathFromObjectStorageKey(
    String objectKey, {
    required String baseDir,
    bool isDirectory = false,
  }) {
    var publicPath = normalizeStoragePath(objectKey, keepTrailingSlash: isDirectory);
    final normalizedBaseDir = normalizeStoragePath(baseDir);
    if (normalizedBaseDir.isNotEmpty) {
      publicPath = publicPath.replaceFirst(RegExp('^${RegExp.escape(normalizedBaseDir)}(/|\$)'), '');
    }
    if (isDirectory) {
      publicPath = ensureDirectoryPathSuffix(publicPath);
    }
    return publicPath;
  }

  /// 删除目录
  Future<bool> deleteDirectory(String path);

  /// 检查指定路径是否为文件
  Future<bool> isFile(String path);

  /// 创建文件
  ///
  /// [path] - 文件路径
  /// [bytes] - 文件内容字节数组
  /// [onProgress] - 可选进度回调
  /// [createDir] - 如果父目录不存在是否自动创建（默认为false），对象存储忽略该字段
  Future<bool> createFile(
    String path,
    Uint8List bytes, {
    StorageProgressFunc? onProgress,
    bool createDir = false,
  });

  /// 上传本地文件到指定路径
  ///
  /// [path] - 目标存储路径
  /// [localFilePath] - 本地文件路径
  /// [onProgress] - 可选进度回调
  /// [createDir] - 如果父目录不存在是否自动创建（默认为false），对象存储忽略该字段
  /// [cancelToken] - 可选取消令牌，触发时尽快中断上传并返回 false（不记错误日志），
  /// 由调用方按令牌状态统一收口为取消
  Future<bool> uploadFile(
    String path,
    String localFilePath, {
    StorageProgressFunc? onProgress,
    bool createDir = false,
    CancelToken? cancelToken,
  });

  /// 下载文件到本地
  ///
  /// [path] - 源文件存储路径
  /// [localPath] - 本地目标路径
  /// [onProgress] - 可选进度回调
  /// [isLocalDir] - 本地路径是否为目录（默认为false）
  /// [cancelToken] - 可选取消令牌，触发时尽快中断下载并返回 false（不记错误日志），
  /// 由调用方按令牌状态统一收口为取消
  Future<bool> downloadFile(
    String path,
    String localPath, {
    StorageProgressFunc? onProgress,
    bool isLocalDir = false,
    CancelToken? cancelToken,
  });

  /// 读取文件内容为字节数组
  ///
  /// [path] - 文件路径
  /// [onProgress] - 可选进度回调
  Future<List<int>?> readFileBytes(
    String path, {
    StorageProgressFunc? onProgress,
  });

  /// 删除文件
  Future<bool> deleteFile(String path);

}
