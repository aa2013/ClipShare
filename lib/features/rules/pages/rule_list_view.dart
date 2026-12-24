import 'package:clipshare/core/constants/default_settings_constants.dart';
import 'package:clipshare/core/database/tables/script_module.dart';
import 'package:clipshare/core/runtime/snowflake/id_provider.dart';
import 'package:clipshare/core/services/rules/rules_provider.dart';
import 'package:clipshare/core/services/script/script_provider.dart';
import 'package:clipshare/features/rules/enums/rules_page_tab.dart';
import 'package:clipshare/features/rules/pages/rule_list/rule_list_callbacks.dart';
import 'package:clipshare/features/rules/pages/rule_list/rules_tab_page.dart';
import 'package:clipshare/features/rules/pages/rule_list/script_modules_tab_page.dart';
import 'package:clipshare/features/rules/pages/rule_list/scripts_tab_page.dart';
import 'package:clipshare/features/rules/providers/rules_page_tab_provider.dart';
import 'package:clipshare/features/rules/utils/rule_list_drafts.dart';
import 'package:clipshare/l10n/l10n.dart';
import 'package:clipshare/shared/extensions/context_extension.dart';
import 'package:clipshare/shared/extensions/number_extension.dart';
import 'package:clipshare/shared/models/dialog_actions.dart';
import 'package:clipshare/shared/models/keyboard_shortcut.dart';
import 'package:clipshare/shared/models/rule/rule_item.dart';
import 'package:clipshare/shared/models/script/script_item.dart';
import 'package:clipshare/shared/utils/dialog.dart';
import 'package:clipshare/shared/utils/log.dart';
import 'package:clipshare/shared/widgets/base/custom_keyboard_listener.dart';
import 'package:clipshare/shared/widgets/info_tip_button.dart';
import 'package:clipshare_ui/clipshare_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_expandable_fab/flutter_expandable_fab.dart';
import 'package:flutter_material_design_icons/flutter_material_design_icons.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

export 'package:clipshare/features/rules/pages/rule_list/rule_list_callbacks.dart';

class RuleListView extends ConsumerStatefulWidget {
  final List<RuleItem> rules;
  final List<ScriptModule> scriptModules;
  final List<ScriptItem> scripts;
  final VoidCallback onRuleDragged;
  final ValueChanged<RuleItem> onRuleItemChanged;
  final OnRuleItemTap onRuleItemTap;
  final ValueChanged<RuleItem> onRuleItemAdd;
  final ValueChanged<Set<int>> onRuleItemRemove;
  final OnScriptModuleItemTap onScriptModuleItemTap;
  final ValueChanged<ScriptModule> onScriptModuleItemAdd;
  final ValueChanged<ScriptModule> onScriptModuleItemRemove;
  final OnScriptItemTap onScriptItemTap;
  final ValueChanged<ScriptItem> onScriptItemAdd;
  final ValueChanged<ScriptItem> onScriptItemRemove;
  final OnScriptItemEnabledChanged onScriptItemEnabledChanged;
  final bool disableRulesDrag;
  final RuleItem? activeRuleItem;
  final ScriptModule? activeLuaModuleItem;
  final ScriptItem? activeScriptItem;

  const RuleListView({
    super.key,
    required this.rules,
    required this.scriptModules,
    required this.scripts,
    required this.onRuleDragged,
    required this.onRuleItemChanged,
    required this.onRuleItemTap,
    required this.onRuleItemAdd,
    required this.onRuleItemRemove,
    required this.onScriptModuleItemTap,
    required this.onScriptModuleItemAdd,
    required this.onScriptModuleItemRemove,
    required this.onScriptItemTap,
    required this.onScriptItemAdd,
    required this.onScriptItemRemove,
    required this.onScriptItemEnabledChanged,
    this.disableRulesDrag = false,
    this.activeRuleItem,
    this.activeLuaModuleItem,
    this.activeScriptItem,
  });

  @override
  ConsumerState<RuleListView> createState() => _RuleListViewState();
}

class _RuleListViewState extends ConsumerState<RuleListView> with SingleTickerProviderStateMixin {
  final TextEditingController searchEditor = TextEditingController();
  late final TabController tabController;
  final rulesController = ScrollController();
  final scriptModulesController = ScrollController();
  final scriptsController = ScrollController();
  static const categories = [
    RulesPageTab.rules,
    RulesPageTab.modules,
    RulesPageTab.scripts,
  ];
  late final controllers = [rulesController, scriptModulesController, scriptsController];
  static const tag = 'RuleListView';
  var multiSelectMode = false;
  final Set<int> selectedRules = {};
  var searchQuery = '';

  RulesPageTab currentTab = .rules;

  /// 桌面端首次进入时是否已按默认规则选中过详情，后续切换页签不再改写选中项。
  var _defaultSelectionPrepared = false;

  bool get isRulesTab => currentTab == .rules;

  ScriptsNotifier get _scriptsNotifier => ref.read(scriptsProvider.notifier);

  RulesExecutorNotifier get _rulesExecutor => ref.read(rulesExecutorProvider.notifier);

  @override
  void initState() {
    super.initState();
    currentTab = ref.read(rulesPageTabProvider);
    tabController = TabController(
      length: categories.length,
      vsync: this,
      initialIndex: categories.indexOf(currentTab),
    );
    tabController.addListener(() {
      final tab = categories[tabController.index];
      if (tab == currentTab) {
        return;
      }
      setState(() {
        currentTab = tab;
      });
      final tabNotifier = ref.read(rulesPageTabProvider.notifier);
      tabNotifier.set(tab);
    });
  }

  /// 桌面端首次进入且尚无选中项时，默认选中当前页签的第一项供右侧详情展示。
  ///
  /// 选中项统一使用副本，避免详情中的未保存修改直接污染运行中的列表对象。
  void _selectDefaultDesktopItem() {
    if (context.isCompactScreen || _defaultSelectionPrepared) {
      return;
    }
    final rulesState = ref.read(rulesExecutorProvider).requireValue;
    final scriptsState = ref.read(scriptsProvider).value;
    // 已有任意选中项时保持现状，页签切换或重建不覆盖用户当前编辑目标。
    if (rulesState.selectedRuleItem != null || rulesState.selectedLuaModuleItem != null || scriptsState?.selectedScript != null) {
      _defaultSelectionPrepared = true;
      return;
    }
    if (currentTab == .scripts) {
      if (scriptsState == null) {
        return;
      }
      _defaultSelectionPrepared = true;
      if (widget.scripts.isEmpty) {
        return;
      }
      final firstScript = widget.scripts.first.copy();
      final scriptsNotifier = _scriptsNotifier;
      final rulesExecutor = _rulesExecutor;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) {
          return;
        }
        scriptsNotifier.updateSelectedScript(firstScript);
        rulesExecutor.updateSelectedRuleItem(null);
        rulesExecutor.updateSelectedScriptModule(null);
      });
      return;
    }
    _defaultSelectionPrepared = true;
    // 规则/模块页签优先选中当前页签第一项，当前页签为空时回退另一类，保持右侧详情可用。
    final firstRule = widget.rules.firstOrNull?.copy();
    final firstModule = widget.scriptModules.firstOrNull?.copy();
    final selectModule = currentTab == .modules ? firstModule != null : firstRule == null;
    final ruleToSelect = selectModule ? null : firstRule;
    final moduleToSelect = selectModule ? firstModule : null;
    if (ruleToSelect == null && moduleToSelect == null) {
      return;
    }
    final rulesExecutor = _rulesExecutor;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) {
        return;
      }
      rulesExecutor.updateSelectedRuleItem(ruleToSelect);
      rulesExecutor.updateSelectedScriptModule(moduleToSelect);
    });
  }

  Widget buildSearchField() {
    return Row(
      children: [
        Expanded(
          child: CInput(
            controller: searchEditor,
            autofocus: true,
            placeholder: l10n.search,
            prefixIcon: const Icon(Icons.search_rounded),
            clearable: true,
            clearTooltip: l10n.clear,
            onClear: () {
              setState(() {
                searchQuery = searchEditor.text;
              });
            },
            onChanged: (text) {
              setState(() {
                searchQuery = text;
              });
            },
          ),
        ),
      ],
    );
  }

  /// 切换指定规则的多选选中状态。
  void _toggleRuleSelected(int ruleId) {
    setState(() {
      if (!selectedRules.remove(ruleId)) {
        selectedRules.add(ruleId);
      }
    });
  }

  /// 长按规则进入多选，并只选中当前规则。
  void _enterMultiSelect(int ruleId) {
    setState(() {
      multiSelectMode = true;
      selectedRules.clear();
      selectedRules.add(ruleId);
    });
  }

  Widget buildListView() {
    return Column(
      children: [
        CSeg(
          stretch: true,
          selectedIndex: tabController.index,
          options: [
            for (var tab in categories)
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(tab.title),
                  if (tab == RulesPageTab.modules) ...[
                    const SizedBox(width: 3),
                    InfoTipButton(
                      text: l10n.modulesTip,
                      tooltip: l10n.tips,
                      // 保留分段控件内默认图标色
                      color: null,
                    ),
                  ],
                ],
              ),
          ],
          onChanged: (index) {
            tabController.animateTo(index);
          },
        ),
        const SizedBox(height: 5),
        Expanded(
          child: TabBarView(
            controller: tabController,
            children: [
              RulesTabPage(
                rules: widget.rules,
                search: searchQuery,
                activeRuleItem: widget.activeRuleItem,
                controller: rulesController,
                multiSelectMode: multiSelectMode,
                selectedRuleIds: selectedRules,
                disableRulesDrag: widget.disableRulesDrag,
                onRuleItemTap: widget.onRuleItemTap,
                onRuleItemChanged: widget.onRuleItemChanged,
                onRuleDragged: widget.onRuleDragged,
                onToggleSelected: _toggleRuleSelected,
                onEnterMultiSelect: _enterMultiSelect,
              ),
              ScriptModulesTabPage(
                modules: widget.scriptModules,
                search: searchQuery,
                activeModule: widget.activeLuaModuleItem,
                controller: scriptModulesController,
                onTap: widget.onScriptModuleItemTap,
                onRemove: widget.onScriptModuleItemRemove,
              ),
              ScriptsTabPage(
                scripts: widget.scripts,
                search: searchQuery,
                activeScript: widget.activeScriptItem,
                controller: scriptsController,
                onTap: widget.onScriptItemTap,
                onRemove: widget.onScriptItemRemove,
                onEnabledChanged: widget.onScriptItemEnabledChanged,
              ),
            ],
          ),
        ),
      ],
    );
  }

  /// 悬浮按钮：小屏使用常规尺寸，桌面使用小尺寸，统一挂气泡提示。
  Widget _buildFabButton({
    required bool small,
    required String heroTag,
    required VoidCallback? onPressed,
    required String tooltip,
    required Widget child,
  }) {
    final Widget button;
    if (small) {
      button = FloatingActionButton.small(
        heroTag: heroTag,
        onPressed: onPressed,
        child: child,
      );
    } else {
      button = FloatingActionButton(
        heroTag: heroTag,
        onPressed: onPressed,
        child: child,
      );
    }
    return CTooltip(
      message: tooltip,
      child: button,
    );
  }

  /// 在当前页签新增一条草稿，并在插入后滚动到列表末尾。
  void _addNewItem() {
    final controller = controllers[tabController.index];
    switch (currentTab) {
      case .rules:
        final idGenerator = ref.read(idProvider);
        final order = widget.rules.length + 1;
        widget.onRuleItemAdd(createRuleDraft(id: idGenerator.nextId(), order: order));
      case .modules:
        final order = widget.scriptModules.length + 1;
        widget.onScriptModuleItemAdd(createScriptModuleDraft(order: order));
      case .scripts:
        final idGenerator = ref.read(idProvider);
        final order = widget.scripts.length + 1;
        widget.onScriptItemAdd(createScriptDraft(id: idGenerator.nextId(), order: order));
    }
    // controller 只会 attach 到当前 tab，切页后需等待帧结束再滚动。
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!controller.hasClients) {
        logger.debug(tag, '$currentTab scroller controller not clients');
        return;
      }
      try {
        controller.animateTo(
          controller.position.maxScrollExtent,
          duration: 200.ms,
          curve: Curves.easeOut,
        );
      } catch (err, stack) {
        logger.error(tag, err, stack);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    _selectDefaultDesktopItem();
    final requestedTab = ref.watch(rulesPageTabProvider);
    if (requestedTab != currentTab) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) {
          return;
        }
        final index = categories.indexOf(requestedTab);
        if (index >= 0 && tabController.index != index) {
          tabController.index = index;
        }
      });
    }
    final isSmallScreen = context.isCompactScreen;
    final fabSize = isSmallScreen ? ExpandableFabSize.regular : ExpandableFabSize.small;
    double distance = isSmallScreen && multiSelectMode ? 145 : 100;
    Widget fabButton({
      required String heroTag,
      required VoidCallback? onPressed,
      required String tooltip,
      required Widget child,
    }) {
      return _buildFabButton(
        small: !isSmallScreen,
        heroTag: heroTag,
        onPressed: onPressed,
        tooltip: tooltip,
        child: child,
      );
    }
    return PopScope(
      canPop: !multiSelectMode,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop || !multiSelectMode) {
          return;
        }
        setState(() {
          multiSelectMode = false;
          selectedRules.clear();
        });
      },
      child: CustomKeyboardListener(
        shortcuts: [
          KeyboardShortcut(
            physicalKeys: {PhysicalKeyboardKey.escape},
            onTrigger: _exitSelectionMode,
          ),
          KeyboardShortcut(
            physicalKeys: {PhysicalKeyboardKey.delete},
            onTrigger: _deleteSelectedRules,
          ),
        ],
        child: Scaffold(
          backgroundColor: Colors.transparent,
          body: Padding(
            padding: 5.insetAll,
            child: Column(
              children: [
                buildSearchField(),
                const SizedBox(height: 5),
                Expanded(child: buildListView()),
              ],
            ),
          ),
          floatingActionButtonLocation: ExpandableFab.location,
          floatingActionButton: ExpandableFab(
            distance: distance,
            type: ExpandableFabType.fan,
            overlayStyle: const ExpandableFabOverlayStyle(blur: 8),
            openButtonBuilder: RotateFloatingActionButtonBuilder(
              fabSize: fabSize,
              // 首页壳内多处 FAB 共存，关闭 Hero tag 避免默认 tag 冲突。
              heroTag: null,
              child: CTooltip(
                message: l10n.moreFilter,
                child: const Icon(Icons.menu),
              ),
            ),
            closeButtonBuilder: DefaultFloatingActionButtonBuilder(
              fabSize: fabSize,
              heroTag: null,
              child: CTooltip(
                message: l10n.close,
                child: const Icon(Icons.close),
              ),
            ),
            children: [
              if (isRulesTab)
                fabButton(
                  heroTag: '$tag.multi-select',
                  onPressed: widget.rules.isEmpty
                      ? null
                      : () {
                          if (selectedRules.length >= widget.rules.length) {
                            setState(() {
                              selectedRules.clear();
                              multiSelectMode = false;
                            });
                            return;
                          }
                          selectedRules.addAll(widget.rules.map((item) => item.id));
                          if (selectedRules.isNotEmpty) {
                            setState(() {
                              multiSelectMode = true;
                            });
                          }
                        },
                  tooltip: selectedRules.length >= widget.rules.length ? l10n.cancelSelectAll : l10n.selectAll,
                  child: Icon(
                    selectedRules.length >= widget.rules.length ? Icons.deselect : Icons.select_all,
                    color: widget.rules.isEmpty ? Colors.grey : null,
                  ),
                ),
              // if (!multiSelectMode)
              //   fabButton(
              //     heroTag: '$tag.import',
              //     onPressed: () {},
              //     tooltip: l10n.import,
              //     child: const Icon(MdiIcons.import),
              //   ),
              // if (multiSelectMode)
              //   fabButton(
              //     heroTag: '$tag.output',
              //     onPressed: () {},
              //     tooltip: l10n.output,
              //     child: const Icon(MdiIcons.export),
              //   ),
              if (multiSelectMode)
                fabButton(
                  heroTag: '$tag.remove',
                  onPressed: _deleteSelectedRules,
                  tooltip: '${l10n.delete} ($selectionDeleteShortcutLabel)',
                  child: const Icon(Icons.delete),
                ),
              if (!multiSelectMode)
                fabButton(
                  heroTag: '$tag.add',
                  onPressed: _addNewItem,
                  tooltip: l10n.add,
                  child: const Icon(Icons.add),
                ),
              if (multiSelectMode)
                fabButton(
                  heroTag: '$tag.exit-select-mode',
                  onPressed: _exitSelectionMode,
                  tooltip: '${l10n.ruleListExitSelectionModeTooltip} ($selectionExitShortcutLabel)',
                  child: const Icon(MdiIcons.cancel),
                ),
            ],
          ),
        ),
      ),
    );
  }

  /// 退出规则多选模式；Esc 快捷键和 FAB 共用该入口，避免不同触发方式状态不一致。
  void _exitSelectionMode() {
    if (!isRulesTab || !multiSelectMode) {
      return;
    }
    _cancelSelect();
  }

  /// 删除当前选中的规则；Delete 快捷键和删除 FAB 共用该入口。
  void _deleteSelectedRules() {
    if (!isRulesTab || !multiSelectMode || selectedRules.isEmpty) {
      return;
    }
    final deletingRuleIds = selectedRules.toSet();
    dialogManager.tips(
      context,
      title: l10n.deleteTips,
      text: l10n.multiDeleteAsk(deletingRuleIds.length.toString()),
      actions: DialogActions(
        cancel: const DialogAction(),
        confirm: DialogAction(
          onPressed: () => _confirmDeleteSelectedRules(deletingRuleIds),
        ),
      ),
    );
  }

  /// 确认后删除弹窗打开时选中的规则，避免弹窗期间选择变化影响删除目标。
  void _confirmDeleteSelectedRules(Set<int> ids) {
    if (ids.isEmpty) {
      return;
    }
    widget.onRuleItemRemove(ids);
    _cancelSelect();
  }

  void _cancelSelect() {
    setState(() {
      multiSelectMode = false;
      selectedRules.clear();
    });
  }
}
