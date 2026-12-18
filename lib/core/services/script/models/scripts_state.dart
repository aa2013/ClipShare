import 'package:clipshare/shared/models/script/script_item.dart';

/// 脚本管理页状态。
class ScriptsState {
  final List<ScriptItem> scripts;
  final ScriptItem? selectedScript;
  final bool activeItemChanged;

  const ScriptsState({
    required this.scripts,
    this.selectedScript,
    this.activeItemChanged = false,
  });
}
