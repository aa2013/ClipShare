import 'package:clipshare/shared/models/drop/external_file_entry.dart';

/// 外部文件进入应用的来源，决定入列后的界面行为。
enum ExternalFileSource {
  /// Android 系统分享/系统打开文件：入列后打开首页发送遮罩。
  androidSystem,

  /// 桌面文件发送热键：选区文件入列后由热键打开独立发送弹窗，不打开首页遮罩。
  desktopHotkey,
}

/// 外部进入应用的文件事件：系统分享、系统打开与桌面选区的归一化批次。
class ExternalFilesEvent {
  /// 可解析为待发送条目的原始文件集合（本地路径或 content uri）。
  final List<ExternalFileEntry> files;

  /// 事件来源。
  final ExternalFileSource source;

  const ExternalFilesEvent(this.files, {required this.source});
}
