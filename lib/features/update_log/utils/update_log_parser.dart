import 'package:clipshare/features/update_log/enums/update_log_entry_kind.dart';
import 'package:clipshare/features/update_log/models/update_log_entry.dart';
import 'package:clipshare/features/update_log/models/update_log_release.dart';

/// 解析随包分发的更新日志 Markdown。
///
/// 资产按 `# 🏷️<version>` 分版本，条目以 `+ ` 开头并带类别 emoji，
/// 版本兼容提示以 `> ` 开头独立成行。
abstract final class UpdateLogParser {
  static const _addedIcon = '✨';
  static const _fixedIcon = '🛠️';
  static const _improvedIcon = '⚡';
  static const _versionPrefix = '# 🏷️';
  static const _notePrefix = '> ';

  /// 将日志文本解析为按版本分组的条目列表；无法识别的分类归入 [UpdateLogEntryKind.other]。
  static List<UpdateLogRelease> parse(String source) {
    final releases = <UpdateLogRelease>[];
    List<UpdateLogEntry>? currentEntries;
    for (final rawLine in source.split('\n')) {
      final trimmed = rawLine.trim();
      if (trimmed.isEmpty) {
        continue;
      }
      if (trimmed.startsWith(_versionPrefix)) {
        final version = trimmed.substring(_versionPrefix.length).trim();
        currentEntries = <UpdateLogEntry>[];
        releases.add(UpdateLogRelease(version: version, entries: currentEntries));
        continue;
      }
      currentEntries ??= <UpdateLogEntry>[];
      if (releases.isEmpty) {
        releases.add(UpdateLogRelease(version: '', entries: currentEntries));
      }
      if (trimmed.startsWith(_notePrefix)) {
        currentEntries.add(UpdateLogEntry(kind: .note, text: trimmed.substring(_notePrefix.length).trim()));
        continue;
      }
      final body = trimmed.startsWith('+ ') ? trimmed.substring(2).trim() : trimmed;
      currentEntries.add(_buildEntry(body));
    }
    return releases;
  }

  /// 按行首 emoji 判定条目类别并剥离前缀。
  static UpdateLogEntry _buildEntry(String body) {
    if (body.startsWith(_addedIcon)) {
      return UpdateLogEntry(kind: .added, text: body.substring(_addedIcon.length).trim());
    }
    if (body.startsWith(_fixedIcon)) {
      return UpdateLogEntry(kind: .fixed, text: body.substring(_fixedIcon.length).trim());
    }
    if (body.startsWith(_improvedIcon)) {
      return UpdateLogEntry(kind: .improved, text: body.substring(_improvedIcon.length).trim());
    }
    return UpdateLogEntry(kind: .other, text: body);
  }
}
