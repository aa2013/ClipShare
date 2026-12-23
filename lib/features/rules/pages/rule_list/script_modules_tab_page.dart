import 'package:clipshare/core/database/tables/script_module.dart';
import 'package:clipshare/features/rules/pages/rule_list/rule_list_callbacks.dart';
import 'package:clipshare/features/rules/utils/rule_list_utils.dart';
import 'package:clipshare/features/rules/widgets/rule_list_tab_body.dart';
import 'package:clipshare/features/rules/widgets/script_module_card.dart';
import 'package:clipshare/l10n/l10n.dart';
import 'package:clipshare/shared/extensions/context_extension.dart';
import 'package:clipshare/shared/extensions/string_extension.dart';
import 'package:material_ui/material_ui.dart';

/// 脚本模块页签子页：按模块名与显示名过滤，删除前确认。
class ScriptModulesTabPage extends StatelessWidget {
  final List<ScriptModule> modules;
  final String search;
  final ScriptModule? activeModule;
  final ScrollController? controller;
  final OnScriptModuleItemTap onTap;
  final ValueChanged<ScriptModule> onRemove;

  const ScriptModulesTabPage({
    super.key,
    required this.modules,
    required this.search,
    required this.activeModule,
    required this.controller,
    required this.onTap,
    required this.onRemove,
  });

  /// 按搜索词过滤模块名与显示名；空搜索词返回原始列表。
  List<ScriptModule> _filteredModules() {
    if (search.isNullOrEmpty) {
      return modules;
    }
    return modules
        .where((module) => ruleListMatchesSearch(search, [module.moduleName, module.displayName]))
        .toList();
  }

  @override
  Widget build(BuildContext context) {
    final isSmallScreen = context.isCompactScreen;
    final activeModuleName = activeModule?.moduleName;
    return RuleListTabBody<ScriptModule>(
      items: _filteredModules(),
      controller: controller,
      itemBuilder: (context, module, index) {
        return ScriptModuleCard(
          scriptModule: module,
          isActive: !isSmallScreen && module.moduleName == activeModuleName,
          onTap: () async {
            await onTap(module);
          },
          onDeleteTap: () {
            showRuleListDeleteConfirm(
              context,
              text: l10n.ruleListDeleteModuleConfirm,
              onConfirm: () => onRemove(module),
            );
          },
        );
      },
    );
  }
}
