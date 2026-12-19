import 'package:clipshare/core/database/tables/history.dart';

/// 某条历史正在执行的脚本信息。
class HistoryScriptRunInfo {
  final int scriptId;
  final String scriptName;

  const HistoryScriptRunInfo({
    required this.scriptId,
    required this.scriptName,
  });
}

/// 历史脚本执行结果状态。
enum HistoryScriptRunStatus {
  success,
  failed,
}

/// 历史脚本执行完成后的结果，供调用方决定提示文案与刷新快照。
class HistoryScriptRunOutcome {
  final HistoryScriptRunStatus status;
  final String? errorMessage;

  /// 脚本写回数据库后的更新记录；仅持久化成功时提供。
  final History? updatedHistory;

  const HistoryScriptRunOutcome(
    this.status, {
    this.errorMessage,
    this.updatedHistory,
  });
}
