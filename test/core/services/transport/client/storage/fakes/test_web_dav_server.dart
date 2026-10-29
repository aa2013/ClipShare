import 'dart:async';
import 'dart:convert';
import 'dart:io';

/// 测试用 WebDAV 条目：目录或文件字节。
class StoredEntry {
  final bool isDirectory;
  List<int> bytes;

  StoredEntry.directory() : isDirectory = true, bytes = const <int>[];

  StoredEntry.file(this.bytes) : isDirectory = false;
}

/// 最小 WebDAV 测试服务端，只覆盖存储补拉/上传回归场景需要的协议子集。
///
/// 覆盖方法：GET / PUT / DELETE / MKCOL / PROPFIND（含 Depth 子项）。
class TestWebDavServer {
  /// 服务端 URL 自带的路径前缀（如 `/remote.php/dav/files/tester`），空串表示挂在根路径。
  final String pathPrefix;

  TestWebDavServer({this.pathPrefix = ''});

  late final HttpServer _server;
  final Map<String, StoredEntry> _entries = <String, StoredEntry>{
    '/': StoredEntry.directory(),
  };
  final List<String> requests = <String>[];
  final Set<String> _mkColFailPaths = <String>{};
  final Set<String> _mkColFailOncePaths = <String>{};
  final Set<String> _putFailPaths = <String>{};
  final Set<String> _putFailOncePaths = <String>{};

  Uri get uri => Uri.parse('http://127.0.0.1:${_server.port}$pathPrefix');

  Future<void> start() async {
    _server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    _server.listen(_handleRequest);
  }

  Future<void> dispose() async {
    await _server.close(force: true);
  }

  Future<void> writeJson(String path, Map<String, dynamic> json) {
    return writeBytes(path, utf8.encode(jsonEncode(json)));
  }

  /// 允许测试显式创建空目录，覆盖只列目录不写文件的场景。
  Future<void> createDirectory(String path) async {
    final normalizedPath = _normalizeLiteral(path);
    _ensureParentDirectories(normalizedPath);
    _entries.putIfAbsent(normalizedPath, StoredEntry.directory);
  }

  /// 为指定目录制造 MKCOL 失败，便于稳定复现初始化阶段错误。
  void failMkCol(String path) {
    _mkColFailPaths.add(_normalizeLiteral(path));
  }

  /// 让指定路径的下一次 MKCOL 请求失败，便于验证直建失败后的级联回退。
  void failMkColOnce(String path) {
    _mkColFailOncePaths.add(_normalizeLiteral(path));
  }

  /// 让指定路径的所有 PUT 请求失败，便于验证最终重试失败的返回结果。
  void failPut(String path) {
    _putFailPaths.add(_normalizeLiteral(path));
  }

  /// 让指定路径的下一次 PUT 请求失败，便于验证文件直写回退流程。
  void failPutOnce(String path) {
    _putFailOncePaths.add(_normalizeLiteral(path));
  }

  Future<void> writeBytes(String path, List<int> bytes) async {
    final normalizedPath = _normalizeLiteral(path);
    _ensureParentDirectories(normalizedPath);
    _entries[normalizedPath] = StoredEntry.file(List<int>.from(bytes));
  }

  Future<void> _handleRequest(HttpRequest request) async {
    final requestPath = request.uri.path;
    if (pathPrefix.isNotEmpty && !requestPath.startsWith(pathPrefix)) {
      request.response.statusCode = HttpStatus.notFound;
      await request.response.close();
      return;
    }
    final path = _normalizeRequest(
      pathPrefix.isEmpty ? requestPath : requestPath.substring(pathPrefix.length),
    );
    requests.add('${request.method} $path');
    switch (request.method) {
      case 'GET':
        await _handleGet(request, path);
        return;
      case 'PUT':
        await _handlePut(request, path);
        return;
      case 'DELETE':
        await _handleDelete(request, path);
        return;
      case 'MKCOL':
        await _handleMkCol(request, path);
        return;
      case 'PROPFIND':
        await _handlePropfind(request, path);
        return;
      default:
        request.response.statusCode = HttpStatus.methodNotAllowed;
        await request.response.close();
    }
  }

  Future<void> _handleGet(HttpRequest request, String path) async {
    final entry = _entries[path];
    if (entry == null || entry.isDirectory) {
      request.response.statusCode = HttpStatus.notFound;
      await request.response.close();
      return;
    }
    request.response.statusCode = HttpStatus.ok;
    request.response.add(entry.bytes);
    await request.response.close();
  }

  Future<void> _handlePut(HttpRequest request, String path) async {
    final bytes = await request.fold<List<int>>(
      <int>[],
      (prev, element) => prev..addAll(element),
    );
    if (_putFailPaths.contains(path) || _putFailOncePaths.remove(path)) {
      request.response.statusCode = HttpStatus.internalServerError;
      await request.response.close();
      return;
    }
    _ensureParentDirectories(path);
    _entries[path] = StoredEntry.file(bytes);
    request.response.statusCode = HttpStatus.created;
    await request.response.close();
  }

  Future<void> _handleDelete(HttpRequest request, String path) async {
    if (!_entries.containsKey(path)) {
      request.response.statusCode = HttpStatus.notFound;
      await request.response.close();
      return;
    }
    _entries.removeWhere(
      (entryPath, _) => entryPath == path || entryPath.startsWith('$path/'),
    );
    request.response.statusCode = HttpStatus.noContent;
    await request.response.close();
  }

  Future<void> _handleMkCol(HttpRequest request, String path) async {
    if (_mkColFailPaths.contains(path) || _mkColFailOncePaths.remove(path)) {
      request.response.statusCode = HttpStatus.internalServerError;
      await request.response.close();
      return;
    }
    final parentPath = path.substring(0, path.lastIndexOf('/'));
    final parent = parentPath.isEmpty ? '/' : parentPath;
    final parentEntry = _entries[parent];
    if (parentEntry == null || !parentEntry.isDirectory) {
      request.response.statusCode = HttpStatus.internalServerError;
      await request.response.close();
      return;
    }
    if (_entries.containsKey(path)) {
      request.response.statusCode = HttpStatus.methodNotAllowed;
      await request.response.close();
      return;
    }
    _entries[path] = StoredEntry.directory();
    request.response.statusCode = HttpStatus.created;
    await request.response.close();
  }

  Future<void> _handlePropfind(HttpRequest request, String path) async {
    final entry = _entries[path];
    if (entry == null) {
      request.response.statusCode = HttpStatus.notFound;
      await request.response.close();
      return;
    }
    final depth = request.headers.value('Depth') ?? '0';
    final responses = <String>[
      _buildPropfindResponse(path, entry),
    ];
    if (depth != '0' && entry.isDirectory) {
      final children =
          _entries.entries
              .where((item) => _isDirectChild(path, item.key))
              .toList()
            ..sort((a, b) => a.key.compareTo(b.key));
      for (final child in children) {
        responses.add(_buildPropfindResponse(child.key, child.value));
      }
    }
    request.response.statusCode = HttpStatus.multiStatus;
    request.response.headers.contentType = ContentType(
      'text',
      'xml',
      charset: 'utf-8',
    );
    request.response.write(
      '<?xml version="1.0" encoding="utf-8"?>'
      '<d:multistatus xmlns:d="DAV:">${responses.join()}</d:multistatus>',
    );
    await request.response.close();
  }

  String _buildPropfindResponse(String path, StoredEntry entry) {
    final entryPath = entry.isDirectory && path != '/' ? '$path/' : path;
    final href = _toHrefPath('$pathPrefix$entryPath');
    final displayName =
        entryPath.split('/').where((item) => item.isNotEmpty).lastOrNull ?? '';
    final contentType = entry.isDirectory
        ? 'httpd/unix-directory'
        : 'application/octet-stream';
    final contentLength = entry.isDirectory
        ? '0'
        : entry.bytes.length.toString();
    return '<d:response>'
        '<d:href>$href</d:href>'
        '<d:propstat>'
        '<d:prop>'
        '<d:displayname>$displayName</d:displayname>'
        '<d:getcontentlength>$contentLength</d:getcontentlength>'
        '<d:getcontenttype>$contentType</d:getcontenttype>'
        '<d:getlastmodified>Mon, 29 Jun 2026 00:00:00 GMT</d:getlastmodified>'
        '<d:resourcetype>${entry.isDirectory ? '<d:collection/>' : ''}</d:resourcetype>'
        '</d:prop>'
        '<d:status>HTTP/1.1 200 OK</d:status>'
        '</d:propstat>'
        '</d:response>';
  }

  /// 请求行的路径归一化：请求是编码形式，先逐段解码再逐段编码，得到存储键。
  ///
  /// 与测试构造路径用的 [_normalizeLiteral] 分开，避免把"已编码"与"字面百分号"混为一谈。
  String _normalizeRequest(String path) {
    return _normalizeWith(path, decodeSegments: true);
  }

  /// 测试构造路径的归一化：入参是明文（字面 `%XX` 也是字面量），只做逐段编码。
  String _normalizeLiteral(String path) {
    return _normalizeWith(path, decodeSegments: false);
  }

  String _normalizeWith(String path, {required bool decodeSegments}) {
    final unixPath = path.replaceAll('\\', '/');
    if (unixPath.isEmpty || unixPath == '/') {
      return '/';
    }
    final normalized = unixPath
        .replaceAll(RegExp(r'^/+'), '')
        .replaceAll(RegExp(r'/+'), '/')
        .replaceAll(RegExp(r'/+$'), '');
    if (normalized.isEmpty) {
      return '/';
    }
    final segments = normalized.split('/');
    final decodedSegments = decodeSegments ? segments.map(_decodeSegment) : segments;
    return '/${decodedSegments.map(Uri.encodeComponent).join('/')}';
  }

  /// 解码单个路径段；非法百分号序列按原文处理。
  String _decodeSegment(String segment) {
    try {
      return Uri.decodeFull(segment);
    } on ArgumentError {
      return segment;
    } on FormatException {
      return segment;
    }
  }

  /// 模拟真实服务端：href 里保留 RFC 3986 允许的 sub-delims，不做百分号转义。
  String _toHrefPath(String encodedPath) {
    var hrefPath = encodedPath;
    for (final entry in const {
      '%40': '@',
      '%21': '!',
      '%2A': '*',
      '%27': "'",
      '%3A': ':',
    }.entries) {
      hrefPath = hrefPath.replaceAll(entry.key, entry.value);
    }
    return hrefPath;
  }

  void _ensureParentDirectories(String path) {
    final parts = path.split('/')..removeWhere((item) => item.isEmpty);
    var current = '';
    for (var i = 0; i < parts.length - 1; i++) {
      current += '/${parts[i]}';
      _entries.putIfAbsent(current, StoredEntry.directory);
    }
  }

  bool _isDirectChild(String parent, String child) {
    if (parent == '/') {
      return child != '/' && child.substring(1).split('/').length == 1;
    }
    if (!child.startsWith('$parent/')) {
      return false;
    }
    return child.substring(parent.length + 1).split('/').length == 1;
  }
}

extension on Iterable<String> {
  String? get lastOrNull {
    final iterator = this.iterator;
    if (!iterator.moveNext()) {
      return null;
    }
    var current = iterator.current;
    while (iterator.moveNext()) {
      current = iterator.current;
    }
    return current;
  }
}
