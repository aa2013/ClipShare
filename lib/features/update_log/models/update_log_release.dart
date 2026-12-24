import 'package:clipshare/features/update_log/models/update_log_entry.dart';

/// 单个版本的更新日志分组。
class UpdateLogRelease {
  const UpdateLogRelease({
    required this.version,
    required this.entries,
  });

  /// 版本号文本，如 `v1.5.5`、`1.0.0-beta 7`。
  final String version;

  /// 该版本的变更条目，按原文顺序排列。
  final List<UpdateLogEntry> entries;
}
