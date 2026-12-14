import 'package:clipshare/shared/models/drop/external_file_entry.dart';

/// 外部进入应用的文件事件：系统分享与系统打开的文件归一化批次
class ExternalFilesEvent {
  /// 可解析为待发送条目的原始文件集合（本地路径或 content uri）
  final List<ExternalFileEntry> files;

  const ExternalFilesEvent(this.files);
}
