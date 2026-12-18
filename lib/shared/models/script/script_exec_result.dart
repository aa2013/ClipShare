/// 脚本执行输出。
class ScriptOutput {
  /// 处理后的历史内容。
  final String content;

  /// 是否包含 extracted 更新；未返回该字段时保留原值。
  final bool hasExtracted;

  /// 处理后的提取内容；为空表示清除。
  final String? extracted;

  /// 是否写回数据库；false 时仅作 UI 临时结果。
  final bool persist;

  const ScriptOutput({
    required this.content,
    this.hasExtracted = false,
    this.extracted,
    this.persist = false,
  });
}

/// 脚本执行结果，包含成功标记、解析后的输出与测试日志。
class ScriptExecResult {
  final bool success;
  final String? errorMsg;
  final ScriptOutput? output;
  final List<String> outputs;

  const ScriptExecResult._({
    required this.success,
    this.errorMsg,
    this.output,
    this.outputs = const [],
  });

  factory ScriptExecResult.success(
    ScriptOutput output, {
    List<String> outputs = const [],
  }) {
    return ScriptExecResult._(
      success: true,
      output: output,
      outputs: outputs,
    );
  }

  factory ScriptExecResult.error(
    String error, {
    List<String> outputs = const [],
  }) {
    return ScriptExecResult._(
      success: false,
      errorMsg: error,
      outputs: outputs,
    );
  }
}
