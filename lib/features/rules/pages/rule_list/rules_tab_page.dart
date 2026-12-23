import 'package:clipshare/core/constants/platform_constants.dart';
import 'package:clipshare/features/rules/pages/rule_list/rule_list_callbacks.dart';
import 'package:clipshare/features/rules/utils/rule_list_utils.dart';
import 'package:clipshare/features/rules/widgets/rule_card.dart';
import 'package:clipshare/features/rules/widgets/rule_list_tab_body.dart';
import 'package:clipshare/shared/extensions/context_extension.dart';
import 'package:clipshare/shared/extensions/string_extension.dart';
import 'package:clipshare/shared/extensions/time_extension.dart';
import 'package:clipshare/shared/models/rule/rule_item.dart';
import 'package:clipshare/shared/utils/toast.dart';
import 'package:material_ui/material_ui.dart';

/// 规则页签子页：按名称过滤规则，渲染可拖拽卡片并承接多选勾选。
class RulesTabPage extends StatefulWidget {
  final List<RuleItem> rules;
  final String search;
  final RuleItem? activeRuleItem;
  final ScrollController? controller;
  final bool multiSelectMode;
  final Set<int> selectedRuleIds;
  final bool disableRulesDrag;
  final OnRuleItemTap onRuleItemTap;
  final ValueChanged<RuleItem> onRuleItemChanged;
  final VoidCallback onRuleDragged;
  final ValueChanged<int> onToggleSelected;
  final ValueChanged<int> onEnterMultiSelect;

  const RulesTabPage({
    super.key,
    required this.rules,
    required this.search,
    required this.activeRuleItem,
    required this.controller,
    required this.multiSelectMode,
    required this.selectedRuleIds,
    required this.disableRulesDrag,
    required this.onRuleItemTap,
    required this.onRuleItemChanged,
    required this.onRuleDragged,
    required this.onToggleSelected,
    required this.onEnterMultiSelect,
  });

  @override
  State<RulesTabPage> createState() => _RulesTabPageState();
}

class _RulesTabPageState extends State<RulesTabPage> {
  /// 按搜索词过滤规则名称；空搜索词返回原始列表。
  List<RuleItem> _filteredRules() {
    final search = widget.search;
    if (search.isNullOrEmpty) {
      return widget.rules;
    }
    return widget.rules
        .where((rule) => ruleListMatchesSearch(search, [rule.name]))
        .toList();
  }

  /// 启用开关变更：先校验再写入版本与脏标记，最后交由外层保存。
  bool _onEnabledChanged(RuleItem rule, bool enabled) {
    final validateResult = rule.validate();
    if (validateResult != null) {
      toast.warn(context, validateResult);
      return false;
    }
    setState(() {
      rule.enabled = enabled;
      rule.version = DateTime.now().yyyyMMddHHmmss;
      rule.dirty = true;
    });
    widget.onRuleItemChanged(rule);
    return true;
  }

  /// 拖拽重排：标记两端规则版本后交换位置，并通知外层保存。
  void _onReorder(int oldIndex, int newIndex) {
    final oldIndexRule = widget.rules[oldIndex];
    final newIndexRule = widget.rules[newIndex];
    final version = DateTime.now().yyyyMMddHHmmss;
    oldIndexRule.version = version;
    newIndexRule.version = version;
    oldIndexRule.dirty = true;
    newIndexRule.dirty = true;
    setState(() {
      final item = widget.rules.removeAt(oldIndex);
      widget.rules.insert(newIndex, item);
    });
    widget.onRuleDragged();
  }

  @override
  Widget build(BuildContext context) {
    final filteredRules = _filteredRules();
    final isSmallScreen = context.isCompactScreen;
    final activeRuleId = widget.activeRuleItem?.id;
    // 搜索态下拖拽下标与原始顺序不一致，禁止拖拽。
    final dragDisabled = widget.disableRulesDrag || filteredRules.length != widget.rules.length;
    return RuleListTabBody<RuleItem>(
      items: filteredRules,
      controller: widget.controller,
      reorderable: true,
      onReorder: _onReorder,
      itemBuilder: (context, rule, index) {
        return RuleCard(
          key: Key('${rule.id}'),
          orderedIndex: index,
          rule: rule,
          isActive: !isSmallScreen && rule.id == activeRuleId,
          selected: widget.selectedRuleIds.contains(rule.id),
          selectMode: widget.multiSelectMode,
          showDragTooltip: isDesktop,
          disabledDrag: dragDisabled,
          onEnabledChanged: (enabled) => _onEnabledChanged(rule, enabled),
          onTap: () async {
            if (widget.multiSelectMode) {
              widget.onToggleSelected(rule.id);
              return;
            }
            await widget.onRuleItemTap(rule);
          },
          onLongPress: widget.multiSelectMode ? null : () => widget.onEnterMultiSelect(rule.id),
        );
      },
    );
  }
}
