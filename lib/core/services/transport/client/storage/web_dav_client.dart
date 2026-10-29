import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:clipshare/shared/extensions/string_extension.dart';
import 'package:clipshare/shared/models/exception_info.dart';
import 'package:clipshare/shared/models/storage/storage_item.dart';
import 'package:clipshare/shared/models/storage/web_dav_config.dart';
import 'package:clipshare/shared/utils/log.dart';
import 'package:clipshare/shared/utils/parallerl_task.dart';
import 'package:webdav_plus/webdav_plus.dart';

import 'storage_client.dart';

class WebDAVClient extends StorageClient {
  final WebDAVConfig _config;
  late WebdavClient _client;
  static const tag = 'WebDAVClient';

  /// baseDir 的规范形式：明文 + 尾斜杠。
  ///
  /// 配置由路径选择弹窗写入明文（存储客户端对外一律使用明文公开路径），
  /// 这里不再对配置做解码；只在发出请求时由 [_encodePath] 转成传输形式。
  ///
  /// 只有 WebDAV 需要传输编码：对象存储（S3/OSS）的 key 取自 XML 原文，不走 URL 编码。
  String get _baseDir {
    final baseDir = _config.baseDir.unixPath;
    if (baseDir.endsWith(unixDirSeparate)) {
      return baseDir;
    }
    return '$baseDir$unixDirSeparate';
  }

  /// 逐段百分号编码，保留 `/` 分隔。
  ///
  /// 不能把整串交给 `Uri.parse`：路径内含 `#`/`?` 时会被当成 fragment/query 截断。
  String _encodePath(String path) {
    final segments = path.split('/').where((segment) => segment.isNotEmpty);
    return segments.map((segment) => '/${Uri.encodeComponent(segment)}').join();
  }

  WebDAVClient(this._config) {
    _client = WebdavClient.withCredentials(
      _config.username,
      _config.password,
      baseUrl: _config.server,
      // webdav_plus only keeps upload progress when using streaming uploads,
      // and those uploads must authenticate preemptively because streams cannot be replayed after a 401.
      isPreemptive: true,
      userAgent: _config.userAgent,
    );
  }

  void _logStorageError(
    String op,
    Object err,
    StackTrace stack,
    Map<String, Object?> details,
  ) {
    final message = '${_config.toString()} ${formatStorageErrorDetails(op, details)}, err=$err';
    logger.error(tag, message, stack);
  }

  /// 服务端 URL 自带的路径前缀（明文，已去掉尾斜杠）。
  String get _serverPathPrefix {
    final serverPath = decodeStorageName(Uri.tryParse(_config.server)?.path ?? '').unixPath;
    if (serverPath.isEmpty || serverPath == unixDirSeparate) {
      return '';
    }
    return removePathSuffix(serverPath);
  }

  /// 去掉服务器 URL 前缀，返回明文服务端路径。
  ///
  /// 前缀按路径段边界匹配，避免 `/a` 误剥 `/abc`；href 可能是任意百分号编码，先解码再比较。
  String _stripServerPathPrefix(String path) {
    final plainPath = decodeStorageName(path.unixPath);
    final serverPathPrefix = _serverPathPrefix;
    if (serverPathPrefix.isEmpty) {
      return plainPath;
    }
    if (plainPath == serverPathPrefix) {
      return unixDirSeparate;
    }
    if (plainPath.startsWith('$serverPathPrefix$unixDirSeparate')) {
      return plainPath.substring(serverPathPrefix.length);
    }
    return plainPath;
  }

  /// 公开路径（明文）→ WebDAV 客户端路径（含 baseDir，逐段编码）。
  ///
  /// 入参是公开路径，允许带开头的 `/`（文件浏览器以 `/` 表示存储根）；
  /// baseDir 在这里统一拼接，编码只在发出请求前做一次。
  String _toClientPath(String path, {bool isDirectory = false}) {
    final encodedBaseDir = _encodePath(_baseDir);
    final encodedPublicPath = _encodePath(normalizeStoragePath(path));
    if (encodedPublicPath.isEmpty) {
      return isDirectory ? '$encodedBaseDir$unixDirSeparate' : encodedBaseDir;
    }
    final clientPath = '$encodedBaseDir$encodedPublicPath';
    return isDirectory ? ensureDirectoryPathSuffix(clientPath) : clientPath;
  }

  /// 服务端资源路径 → 公开路径（明文、相对 baseDir、无首尾 `/`）。
  ///
  /// 服务端返回的是带服务器 URL 前缀与 baseDir 的完整路径；先在明文空间剥掉两者再返回，
  /// 与 S3/OSS 的 `StorageItem.path` 约定保持一致，
  /// 调用方才能把公开路径直接回灌给 list/downloadFile/readFileBytes 等方法。
  String _toStoragePath(String path, {required bool isDirectory}) {
    final relativePath = _stripBaseDir(_stripServerPathPrefix(path));
    return isDirectory ? ensureDirectoryPathSuffix(relativePath) : removePathSuffix(relativePath);
  }

  /// 去掉明文 baseDir 前缀，按路径段边界匹配。
  String _stripBaseDir(String path) {
    final baseDir = removePathSuffix(_baseDir);
    if (baseDir.isEmpty || baseDir == unixDirSeparate) {
      return removePathPrefix(path);
    }
    if (path == baseDir) {
      return '';
    }
    if (path.startsWith('$baseDir$unixDirSeparate')) {
      return removePathPrefix(path.substring(baseDir.length));
    }
    return removePathPrefix(path);
  }

  List<DavResource> _skipSelfResource(List<DavResource> resources) {
    if (resources.isEmpty) {
      return const [];
    }
    // Per RFC 4918 and webdav_plus docs, directory listing returns the requested collection as the first item.
    return resources.length == 1 ? const [] : resources.sublist(1);
  }

  Future<DavResource?> _readResource(String path, {required bool isDirectory}) async {
    StorageClient.recordClientInvoke('readResource', path: path);
    final resources = await _client.listWithDepth(
      _toClientPath(path, isDirectory: isDirectory),
      0,
    );
    if (resources.isEmpty) {
      return null;
    }
    return resources.first;
  }

  Future<bool> _directoryExistsSilently(String path) async {
    try {
      // 某些 WebDAV 服务端会对已存在目录返回 MKCOL 405，所以失败后再静默确认一次。
      final resource = await _readResource(path, isDirectory: true);
      return resource?.isDirectory == true;
    } catch (_) {
      return false;
    }
  }

  @override
  Future<ExceptionInfo?> testConnect() async {
    try {
      StorageClient.recordClientInvoke('testConnect');
      await _client.listWithDepth(unixDirSeparate, 0);
      return null;
    } catch (err, stack) {
      return ExceptionInfo(err: err, stackTrace: stack);
    }
  }

  @override
  Future<List<StorageItem>> list({String path = '', bool recursive = false}) async {
    path = path.unixPath;
    final dirPath = _toClientPath(path, isDirectory: true);
    final result = <StorageItem>[];
    StorageClient.recordClientInvoke('list', path: path);
    final resources = await _client.list(dirPath);
    final items = _skipSelfResource(resources);
    for (final item in items) {
      final itemPath = _toStoragePath(item.path, isDirectory: item.isDirectory);
      late final List<StorageItem> children;
      if (recursive && item.isDirectory) {
        children = await list(path: itemPath, recursive: true);
      } else {
        children = const [];
      }
      result.add(
        StorageItem(
          path: itemPath,
          // 名称取自明文公开路径，与 S3/OSS 保持一致（href 的百分号编码只用于传输）
          name: removePathSuffix(itemPath).split('/').last,
          isDir: item.isDirectory,
          children: children,
        ),
      );
    }
    result.sort();
    return result;
  }

  //region Directory

  @override
  Future<bool> isDirectory(String path) async {
    path = path.unixPath;
    try {
      final resource = await _readResource(path, isDirectory: true);
      return resource?.isDirectory == true;
    } catch (err, stack) {
      _logStorageError('isDirectory', err, stack, <String, Object?>{'path': path});
      return false;
    }
  }

  /// 先尝试直接创建目标目录，失败后再逐级补齐父目录。
  ///
  /// [path] 为公开存储路径。直接创建失败时不区分具体错误类型，
  /// 统一回退到级联创建，以兼容不支持递归创建目录的 WebDAV 服务端。
  @override
  Future<bool> createDirectory(String path) async {
    final normalizedPath = path.unixPath;
    if (normalizedPath.isEmpty || normalizedPath == unixDirSeparate) {
      return true;
    }
    try {
      await _createDirectoryRequest(normalizedPath);
      return true;
    } catch (_) {
      // 目标已存在时 WebDAV 常返回 MKCOL 失败，先确认目标目录可用再决定是否级联。
      if (await _directoryExistsSilently(normalizedPath)) {
        return true;
      }
      // 目标目录可能因父目录缺失而创建失败，交给级联逻辑补齐路径后重试。
    }
    return _createDirectoryCascade(normalizedPath);
  }

  /// 逐级创建每一层目录，兼容不支持递归建目录的服务端。
  ///
  /// [path] 为已经归一化的公开存储路径。
  Future<bool> _createDirectoryCascade(String path) async {
    final normalizedPath = path.unixPath;
    final segments = normalizedPath.split('/').where((segment) => segment.isNotEmpty);
    final isAbsolutePath = normalizedPath.startsWith('/');
    var currentPath = '';
    for (final segment in segments) {
      if (currentPath.isEmpty) {
        currentPath = isAbsolutePath ? '/$segment' : segment;
      } else {
        currentPath = '$currentPath/$segment';
      }
      if (!await _createDirectoryDirect(currentPath)) {
        return false;
      }
    }
    return true;
  }

  /// 直接向 WebDAV 服务端发送一次 MKCOL 请求。
  ///
  /// [path] 为公开存储路径，调用方负责决定失败后的回退策略。
  Future<void> _createDirectoryRequest(String path) async {
    final normalizedPath = path.unixPath;
    final dirPath = _toClientPath(normalizedPath, isDirectory: true);
    StorageClient.recordClientInvoke('createDirectory', path: normalizedPath);
    await _client.createDirectory(dirPath);
  }

  Future<bool> _createDirectoryDirect(String path) async {
    path = path.unixPath;
    final dirPath = _toClientPath(path, isDirectory: true);
    try {
      await _createDirectoryRequest(path);
      return true;
    } catch (err, stack) {
      if (await _directoryExistsSilently(path)) {
        return true;
      }
      _logStorageError('createDirectoryDirect', err, stack, <String, Object?>{
        'path': path,
        'clientPath': dirPath,
      });
      return false;
    }
  }

  @override
  Future<bool> deleteDirectory(String path) async {
    try {
      path = path.unixPath;
      final isDir = await isDirectory(path);
      if (!isDir) {
        return false;
      }
      StorageClient.recordClientInvoke('deleteDirectory', path: path);
      await _client.delete(_toClientPath(path, isDirectory: true));
      return true;
    } catch (err, stack) {
      _logStorageError('deleteDirectory', err, stack, <String, Object?>{'path': path});
      return false;
    }
  }

  //endregion

  //region File

  @override
  Future<bool> isFile(String path) async {
    path = path.unixPath;
    try {
      final resource = await _readResource(path, isDirectory: false);
      return resource?.isFile == true;
    } catch (err, stack) {
      _logStorageError('isFile', err, stack, <String, Object?>{'path': path});
      return false;
    }
  }

  /// 先直接写入文件，失败后按需级联创建父目录并重试一次。
  ///
  /// [createDir] 为 true 时启用失败回退；首次失败不立即记录错误，
  /// 只有级联失败或重试失败时才将最终错误写入日志。
  @override
  Future<bool> createFile(
    String path,
    Uint8List bytes, {
    StorageProgressFunc? onProgress,
    bool createDir = false,
  }) async {
    path = path.unixPath;
    final filePath = _toClientPath(path, isDirectory: false);
    Object? firstError;
    try {
      await _createFileRequest(path, filePath, bytes);
      onProgress?.call(bytes.length, bytes.length);
      return true;
    } catch (err, stack) {
      firstError = err;
      if (createDir) {
        final dir = (path.split(unixDirSeparate)..removeLast())
            .join(unixDirSeparate);
        final directoryCreated = await createDirectory(dir);
        if (directoryCreated) {
          try {
            await _createFileRequest(path, filePath, bytes);
            onProgress?.call(bytes.length, bytes.length);
            return true;
          } catch (retryErr, retryStack) {
            _logStorageError('createFile', retryErr, retryStack, <String, Object?>{
              'path': path,
              'clientPath': filePath,
              'bytesLength': bytes.length,
              'createDir': createDir,
              'firstError': firstError,
            });
            return false;
          }
        }
      }
      _logStorageError('createFile', err, stack, <String, Object?>{
        'path': path,
        'clientPath': filePath,
        'bytesLength': bytes.length,
        'createDir': createDir,
        'fallback': createDir ? 'createDirectory' : null,
      });
      return false;
    }
  }

  /// 直接向 WebDAV 服务端发送一次文件写入请求。
  ///
  /// [path] 为公开存储路径，[filePath] 为已转换的客户端路径。
  Future<void> _createFileRequest(
    String path,
    String filePath,
    Uint8List bytes,
  ) async {
    StorageClient.recordClientInvoke('createFile', path: path);
    await _client.putStream(
      filePath,
      Stream<List<int>>.value(bytes),
      bytes.length,
      'application/octet-stream',
    );
  }

  /// 先直接上传文件，失败后按需级联创建父目录并重试一次。
  ///
  /// 部分 WebDAV 服务端（如 Apache mod_dav）不会在 PUT 时自动补建中间目录，
  /// 目标目录缺失时会直接返回 403，因此 [createDir] 为 true 时启用目录回退；
  /// 取消令牌触发时中止本次上传并断开连接。
  @override
  Future<bool> uploadFile(
    String path,
    String localFilePath, {
    StorageProgressFunc? onProgress,
    bool createDir = false,
    CancelToken? cancelToken,
  }) async {
    path = path.unixPath;
    try {
      final file = File(localFilePath);
      if (!await file.exists()) {
        return false;
      }
      final filePath = _toClientPath(path, isDirectory: false);
      try {
        await _uploadFileRequest(path, filePath, file, onProgress, cancelToken);
        return true;
      } catch (err) {
        if ((cancelToken?.isCanceled ?? false) || !createDir) {
          rethrow;
        }
        // 目标目录可能因父目录缺失而上传失败，先补齐目录再重试。
        final dir = (path.split(unixDirSeparate)..removeLast())
            .join(unixDirSeparate);
        if (!await createDirectory(dir)) {
          rethrow;
        }
      }
      try {
        await _uploadFileRequest(path, filePath, file, onProgress, cancelToken);
        return true;
      } catch (retryErr, retryStack) {
        if (cancelToken?.isCanceled ?? false) {
          // 取消不是故障，不记录错误日志
          return false;
        }
        _logStorageError('uploadFile', retryErr, retryStack, <String, Object?>{
          'path': path,
          'localFilePath': localFilePath,
          'createDir': createDir,
          'fallback': 'createDirectory',
        });
        return false;
      }
    } catch (err, stack) {
      if (cancelToken?.isCanceled ?? false) {
        // 取消不是故障，不记录错误日志
        return false;
      }
      _logStorageError('uploadFile', err, stack, <String, Object?>{
        'path': path,
        'localFilePath': localFilePath,
        'createDir': createDir,
        'fallback': createDir ? 'createDirectory' : null,
      });
      return false;
    }
  }

  /// 直接向 WebDAV 服务端发送一次文件上传请求。
  ///
  /// [path] 为公开存储路径，[filePath] 为已转换的客户端路径。
  Future<void> _uploadFileRequest(
    String path,
    String filePath,
    File file,
    StorageProgressFunc? onProgress,
    CancelToken? cancelToken,
  ) async {
    StorageClient.recordClientInvoke('uploadFile', path: path);
    // 中止信号由取消令牌驱动，abortTrigger 完成时插件会断开本次上传连接
    final abortTrigger = Completer<void>();
    final registration = cancelToken?.register(() {
      if (!abortTrigger.isCompleted) {
        abortTrigger.complete();
      }
    });
    try {
      await _client.putFileStream(
        filePath,
        file,
        onProgress: onProgress,
        abortTrigger: cancelToken == null ? null : abortTrigger.future,
      );
    } finally {
      registration?.dispose();
    }
  }

  @override
  Future<bool> downloadFile(
    String path,
    String localPath, {
    StorageProgressFunc? onProgress,
    bool isLocalDir = false,
    CancelToken? cancelToken,
  }) async {
    path = path.unixPath;
    try {
      final filePath = _toClientPath(path, isDirectory: false);
      if (!await isFile(path)) {
        return false;
      }
      final resource = await _readResource(path, isDirectory: false);
      if (resource == null) {
        return false;
      }
      Directory localDir;
      if (!isLocalDir) {
        localDir = File(localPath).parent;
      } else {
        localDir = Directory(localPath);
        localPath = localDir.uri.resolve(resource.name).toFilePath();
      }
      await localDir.create(recursive: true);
      StorageClient.recordClientInvoke('downloadFile', path: path);
      // 中止信号由取消令牌驱动，abortTrigger 完成时插件会断开本次下载连接
      final abortTrigger = Completer<void>();
      final registration = cancelToken?.register(() {
        if (!abortTrigger.isCompleted) {
          abortTrigger.complete();
        }
      });
      try {
        await _client.downloadToFile(
          filePath,
          localPath,
          onProgress: onProgress,
          abortTrigger: cancelToken == null ? null : abortTrigger.future,
        );
        return true;
      } finally {
        registration?.dispose();
      }
    } catch (err, stack) {
      if (cancelToken?.isCanceled ?? false) {
        // 取消不是故障，不记录错误日志
        return false;
      }
      _logStorageError('downloadFile', err, stack, <String, Object?>{
        'path': path,
        'localPath': localPath,
        'isLocalDir': isLocalDir,
      });
      return false;
    }
  }

  @override
  Future<List<int>?> readFileBytes(
    String path, {
    StorageProgressFunc? onProgress,
  }) async {
    path = path.unixPath;
    try {
      // WebDAV GET 失败即可表达文件不存在或不可读，避免读取前额外探测文件类型。
      StorageClient.recordClientInvoke('readFileBytes', path: path);
      final bytes = await _client.get(_toClientPath(path, isDirectory: false));
      onProgress?.call(bytes.length, bytes.length);
      return bytes;
    } catch (err, stack) {
      _logStorageError('readFileBytes', err, stack, <String, Object?>{'path': path});
      return null;
    }
  }

  @override
  Future<bool> deleteFile(String path) async {
    try {
      path = path.unixPath;
      final isFile = await this.isFile(path);
      if (!isFile) {
        return false;
      }
      StorageClient.recordClientInvoke('deleteFile', path: path);
      await _client.delete(_toClientPath(path, isDirectory: false));
      return true;
    } catch (err, stack) {
      _logStorageError('deleteFile', err, stack, <String, Object?>{'path': path});
      return false;
    }
  }

  //endregion
}
