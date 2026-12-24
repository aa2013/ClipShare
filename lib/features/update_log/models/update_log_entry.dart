import 'package:clipshare/features/update_log/enums/update_log_entry_kind.dart';

/// 更新日志中的单条变更。
class UpdateLogEntry {
  const UpdateLogEntry({
    required this.kind,
    required this.text,
  });

  /// 变更类别，由条目行首 emoji 判定。
  final UpdateLogEntryKind kind;

  /// 去除类别 emoji 与列表前缀后的正文。
  final String text;
}
