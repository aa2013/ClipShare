/// 存储中转的文件信息，与文件本体一同上传，接收端据此获取文件名、大小与摘要
class StorageFileInfo {
  /// 协议文件名，可携带相对路径
  final String fileName;

  /// 文件总大小
  final int size;

  /// 源文件 MD5（十六进制）；接收端缺失时只校验字节数
  final String? md5;

  const StorageFileInfo({
    required this.fileName,
    required this.size,
    this.md5,
  });

  factory StorageFileInfo.fromJson(Map<String, dynamic> json) {
    return StorageFileInfo(
      fileName: json['fileName'] as String,
      size: (json['size'] as num).toInt(),
      md5: json['md5'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'fileName': fileName,
      'size': size,
      if (md5 != null) 'md5': md5,
    };
  }
}
