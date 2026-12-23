import 'package:clipshare/features/rules/pages/rule_list/rule_list_callbacks.dart';
import 'package:clipshare/features/rules/utils/rule_list_utils.dart';
import 'package:clipshare/features/rules/widgets/rule_list_tab_body.dart';
import 'package:clipshare/features/rules/widgets/script_card.dart';
import 'package:clipshare/l10n/l10n.dart';
import 'package:clipshare/shared/extensions/context_extension.dart';
import 'package:clipshare/shared/extensions/string_extension.dart';
import 'package:clipshare/shared/models/script/script_item.dart';
import 'package:material_ui/material_ui.dart';

/// 脚本页签子页：按名称与描述过滤，承载启用切换与删除确认。
class ScriptsTabPage extends StatelessWidget {
  final List<ScriptItem> scripts;
  final String search;
  final ScriptItem? activeScript;
  final ScrollController? controller;
  final OnScriptItemTap onTap;
  final ValueChanged<ScriptItem> onRemove;
  final OnScriptItemEnabledChanged onEnabledChanged;

  const ScriptsTabPage({
    super.key,
    required this.scripts,
    required this.search,
    required this.activeScript,
    required this.controller,
    required this.onTap,
    required this.onRemove,
    required this.onEnabledChanged,
  });

  /// 按搜索词过滤脚本名称与描述；空搜索词返回原始列表。
  List<ScriptItem> _filteredScripts() {
    if (search.isNullOrEmpty) {
      return scripts;
    }
    return scripts
        .where((script) => ruleListMatchesSearch(search, [script.name, script.description]))
        .toList();
  }

  @override
  Widget build(BuildContext context) {
    final isSmallScreen = context.isCompactScreen;
    final activeScriptId = activeScript?.id;
    return RuleListTabBody<ScriptItem>(
      items: _filteredScripts(),
      controller: controller,
      itemBuilder: (context, script, index) {
        return ScriptCard(
          key: ValueKey(script.id),
          script: script,
          isActive: !isSmallScreen && script.id == activeScriptId,
          onTap: () async {
            await onTap(script);
          },
          onDeleteTap: () {
            showRuleListDeleteConfirm(
              context,
              text: l10n.scriptListDeleteConfirm(script.name),
              onConfirm: () => onRemove(script),
            );
          },
          onEnabledChanged: (enabled) => onEnabledChanged(script, enabled),
        );
      },
    );
  }
}
