import 'package:clipshare/l10n/l10n.dart';

/// 脚本测试面板的页签标识。
enum ScriptTestPanelTab {
  params,
  compileInfo,
  output,
  runResult;

  /// 当前语言下的页签标题。
  String get title => switch (this) {
    .params => l10n.scriptTestPanelParamsTab,
    .compileInfo => l10n.scriptTestPanelCompileInfoTab,
    .output => l10n.scriptTestPanelOutputTab,
    .runResult => l10n.scriptTestPanelRunResultTab,
  };
}
