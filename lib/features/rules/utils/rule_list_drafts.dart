import 'package:clipshare/core/database/tables/script_module.dart';
import 'package:clipshare/l10n/l10n.dart';
import 'package:clipshare/scripts/lua/script_template.dart';
import 'package:clipshare/shared/enums/history_content_type.dart';
import 'package:clipshare/shared/enums/support_platform.dart';
import 'package:clipshare/shared/extensions/time_extension.dart';
import 'package:clipshare/shared/models/rule/rule_item.dart';
import 'package:clipshare/shared/models/rule/rule_regex_content.dart';
import 'package:clipshare/shared/models/rule/rule_script_content.dart';
import 'package:clipshare/shared/models/script/script_item.dart';

/// 构造一条新建规则草稿，默认关闭并标记为未入库的新数据。
RuleItem createRuleDraft({required int id, required int order}) {
  return RuleItem(
    id: id,
    version: DateTime.now().yyyyMMddHHmmss,
    name: 'Rule$order',
    platforms: SupportPlatForm.values.toSet(),
    sources: {},
    trigger: .onCopy,
    type: .regex,
    regex: RuleRegexContent(
      mainRegex: '',
      allowExtractData: false,
      extractRegex: '',
      allowAddTag: false,
      tags: {},
      preventSync: false,
      isFinal: false,
      mode: .defaultMode,
    ),
    script: RuleScriptContent(
      language: .lua,
      content: '',
    ),
    enabled: false,
    order: order,
    isNewData: true,
  );
}

/// 构造一个新建脚本模块草稿，模块名与显示名按序号生成。
ScriptModule createScriptModuleDraft({required int order}) {
  final name = 'Module$order';
  final module = ScriptModule(
    moduleName: name,
    displayName: name,
    language: .lua,
    source: '',
    version: 0,
  );
  // 新建状态由 ScriptModule 扩展保存，避免污染数据库字段。
  module.isNewData = true;
  return module;
}

/// 构造一个新建脚本草稿，脚本内容使用默认 Lua 模板。
ScriptItem createScriptDraft({required int id, required int order}) {
  return ScriptItem(
    id: id,
    name: l10n.scriptDefaultName(order.toString()),
    description: '',
    supportedTypes: {HistoryContentType.text},
    scriptContent: scriptTemplateLua,
    enabled: false,
    order: order,
    version: 0,
    isNewData: true,
  );
}
