/// 外部进入应用的文件条目：本地路径或 Android content uri。
///
/// 本地路径在解析待发条目时才读取文件大小；content uri 无法用 dart:io 访问，
/// 文件名与大小由来源侧解析后携带。
class ExternalFileEntry {
  const ExternalFileEntry({
    required this.path,
    this.isUri = false,
    this.fileName,
    this.size,
  });

  /// 本地文件路径或 content uri。
  final String path;

  /// 是否为 content uri。
  final bool isUri;

  /// content uri 的文件名；本地路径条目为 null。
  final String? fileName;

  /// content uri 的文件大小；本地路径条目为 null。
  final int? size;
}
