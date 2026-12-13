import 'dart:async';
import 'dart:io';

import 'package:clipshare/core/constants/platform_constants.dart';
import 'package:clipshare/shared/models/drop/external_file_entry.dart';
import 'package:clipshare/shared/models/drop/external_files_event.dart';
import 'package:clipshare/shared/utils/log.dart';
import 'package:clipshare_clipboard_listener/clipboard_manager.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'desktop_selected_files_provider.g.dart';

/// 读取桌面/资源管理器当前选中项并派发外部文件事件。
@Riverpod(keepAlive: true)
class DesktopSelectedFilesNotifier extends _$DesktopSelectedFilesNotifier {
  static const tag = 'DesktopSelectedFilesNotifier';

  final _events = StreamController<ExternalFilesEvent>.broadcast();

  Stream<ExternalFilesEvent> get events => _events.stream;

  @override
  void build() {
    ref.onDispose(_events.close);
  }

  /// 读取桌面或资源管理器当前选中的文件/文件夹，仅 Windows 支持。
  ///
  /// 原生实现按前台窗口匹配资源管理器，必须在弹窗显示/聚焦前调用；
  /// 空路径与非文件系统项（如「此电脑」）会被过滤。
  Future<List<ExternalFileEntry>> readSelectedEntries() async {
    if (!isWindows) {
      return const [];
    }
    try {
      final result = await clipboardManager.getSelectedFiles();
      if (!result.succeed) {
        return const [];
      }
      final entries = <ExternalFileEntry>[];
      for (final path in result.list) {
        if (path.isEmpty) {
          continue;
        }
        final type = FileSystemEntity.typeSync(path);
        if (type != .file && type != .directory) {
          continue;
        }
        entries.add(ExternalFileEntry(path: path));
      }
      return entries;
    } catch (err, stack) {
      logger.error(tag, err, stack);
      return const [];
    }
  }

  /// 派发桌面热键选区事件，供外部文件消费侧解析入列。
  void emitSelectedEntries(List<ExternalFileEntry> entries) {
    if (entries.isEmpty) {
      return;
    }
    _events.add(ExternalFilesEvent(entries, source: .desktopHotkey));
  }
}
