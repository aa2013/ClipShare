import 'dart:async';

import 'package:clipshare/core/constants/default_settings_constants.dart';
import 'package:clipshare/core/constants/platform_constants.dart';
import 'package:clipshare/core/database/tables/script_module.dart';
import 'package:clipshare/core/runtime/snowflake/id_provider.dart';
import 'package:clipshare/core/services/rules/rules_provider.dart';
import 'package:clipshare/core/services/script/script_provider.dart';
import 'package:clipshare/core/services/script/script_template.dart';
import 'package:clipshare/features/rules/enums/rules_page_tab.dart';
import 'package:clipshare/features/rules/providers/rules_page_tab_provider.dart';
import 'package:clipshare/features/rules/widgets/rule_card.dart';
import 'package:clipshare/features/rules/widgets/script_card.dart';
import 'package:clipshare/features/rules/widgets/script_module_card.dart';
import 'package:clipshare/l10n/l10n.dart';
import 'package:clipshare/shared/enums/history_content_type.dart';
import 'package:clipshare/shared/enums/support_platform.dart';
import 'package:clipshare/shared/extensions/context_extension.dart';
import 'package:clipshare/shared/extensions/number_extension.dart';
import 'package:clipshare/shared/extensions/string_extension.dart';
import 'package:clipshare/shared/extensions/time_extension.dart';
import 'package:clipshare/shared/models/dialog_actions.dart';
import 'package:clipshare/shared/models/keyboard_shortcut.dart';
import 'package:clipshare/shared/models/rule/rule_item.dart';
import 'package:clipshare/shared/models/rule/rule_regex_content.dart';
import 'package:clipshare/shared/models/rule/rule_script_content.dart';
import 'package:clipshare/shared/models/script/script_item.dart';
import 'package:clipshare/shared/utils/dialog.dart';
import 'package:clipshare/shared/utils/log.dart';
import 'package:clipshare/shared/utils/toast.dart';
import 'package:clipshare/shared/widgets/base/custom_keyboard_listener.dart';
import 'package:clipshare/shared/widgets/base/reorderable_proxy.dart';
import 'package:clipshare_ui/clipshare_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_expandable_fab/flutter_expandable_fab.dart';
import 'package:flutter_material_design_icons/flutter_material_design_icons.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

typedef OnRuleItemTap = FutureOr<bool> Function(RuleItem item);
typedef OnScriptModuleItemTap = FutureOr<bool> Function(ScriptModule item);
typedef OnScriptItemTap = FutureOr<bool> Function(ScriptItem item);
typedef OnScriptItemEnabledChanged = FutureOr<bool> Function(
  ScriptItem script,
  bool enabled,
);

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
  RuleItem? activeRuleItem;
  ScriptModule? activeScriptModuleItem;
  ScriptItem? activeScriptItem;
  List<RuleItem> searchRules = [];
  List<ScriptModule> searchScriptModules = [];
  List<ScriptItem> searchScripts = [];

  RulesPageTab currentTab = .rules;

  bool get isRulesTab => currentTab == .rules;

  @override
  void initState() {
    super.initState();
    searchRules = List.from(widget.rules);
    searchScriptModules = List.from(widget.scriptModules);
    searchScripts = List.from(widget.scripts);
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
      final previousTab = currentTab;
      setState(() {
        currentTab = tab;
      });
      if (previousTab == .scripts) {
        final scriptsNotifier = ref.read(scriptsProvider.notifier);
        scriptsNotifier.updateActiveItemChanged(false);
      }
      final tabNotifier = ref.read(rulesPageTabProvider.notifier);
      tabNotifier.set(tab);
    });
    updateActiveItem();
  }

  void _selectDefaultDesktopItem() {
    if (context.isCompactScreen) {
      return;
    }
    if (currentTab == .scripts) {
      final scriptsState = ref.read(scriptsProvider).value;
      if (scriptsState == null || scriptsState.selectedScript != null) {
        return;
      }
      if (widget.scripts.isEmpty) {
        return;
      }
      final firstScript = widget.scripts.first.copy();
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) {
          return;
        }
        final scriptsNotifier = ref.read(scriptsProvider.notifier);
        scriptsNotifier.updateSelectedScript(firstScript);
        final rulesExecutor = ref.read(rulesExecutorProvider.notifier);
        rulesExecutor.updateSelectedRuleItem(null);
        rulesExecutor.updateSelectedScriptModule(null);
      });
      return;
    }
    final rulesState = ref.read(rulesExecutorProvider).requireValue;
    if (rulesState.selectedRuleItem != null) {
      return;
    }
    if (rulesState.selectedLuaModuleItem != null) {
      return;
    }
    if (rulesState.rules.isEmpty) {
      return;
    }
    final rulesExecutor = ref.read(rulesExecutorProvider.notifier);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      rulesExecutor.updateSelectedRuleItem(rulesState.rules[0]);
    });
  }

  @override
  void didUpdateWidget(covariant RuleListView oldWidget) {
    updateSearchResult();
    updateActiveItem();
    super.didUpdateWidget(oldWidget);
  }

  void updateActiveItem() {
    activeRuleItem = widget.activeRuleItem;
    activeScriptModuleItem = widget.activeLuaModuleItem;
    activeScriptItem = widget.activeScriptItem;
  }

  void updateSearchResult() {
    final search = searchEditor.text;
    searchRules = widget.rules.where((e) => search.isNullOrEmpty || e.name.containsIgnoreCase(search)).toList();
    searchScriptModules = widget.scriptModules
        .where(
          (e) => search.isNullOrEmpty || e.moduleName.containsIgnoreCase(search) || e.displayName.containsIgnoreCase(search),
        )
        .toList();
    searchScripts = widget.scripts
        .where(
          (e) =>
              search.isNullOrEmpty ||
              e.name.containsIgnoreCase(search) ||
              e.description.containsIgnoreCase(search),
        )
        .toList();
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
                updateSearchResult();
              });
            },
            onChanged: (text) {
              setState(() {
                updateSearchResult();
              });
            },
          ),
        ),
      ],
    );
  }

  Widget buildRuleCard(BuildContext context, RuleItem rule, [int? orderedIndex]) {
    final isSmallScreen = context.isCompactScreen;
    return RuleCard(
      key: Key('${rule.id}'),
      orderedIndex: orderedIndex,
      rule: rule,
      isActive: !isSmallScreen && rule.id == activeRuleItem?.id && currentTab == .rules,
      selected: selectedRules.contains(rule.id),
      selectMode: multiSelectMode,
      showDragTooltip: isDesktop,
      disabledDrag: widget.disableRulesDrag || searchRules.length != widget.rules.length,
      onEnabledChanged: (enabled) {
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
      },
      onTap: () async {
        if (multiSelectMode) {
          return;
        }
        final success = await widget.onRuleItemTap(rule);
        if (success) {
          setState(() {
            activeRuleItem = rule;
            activeScriptModuleItem = null;
          });
        }
      },
      onLongPress: !multiSelectMode
          ? () {
              setState(() {
                multiSelectMode = true;
                selectedRules.clear();
                selectedRules.add(rule.id);
              });
            }
          : null,
      onSelectedChanged: (checked) {
        setState(() {
          if (checked) {
            selectedRules.add(rule.id);
          } else {
            selectedRules.remove(rule.id);
          }
        });
      },
    );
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
                    CIconButton(
                      size: .xs,
                      tooltip: l10n.tips,
                      icon: const Icon(Icons.info_outline),
                      onPressed: () {
                        dialogManager.tips(context, text: l10n.modulesTip);
                      },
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
              buildRulesListView(),
              buildLibsListView(),
              buildScriptsListView(),
            ],
          ),
        ),
      ],
    );
  }

  Widget buildRulesListView() {
    if (searchRules.isEmpty) {
      return CEmpty(text: l10n.emptyData);
    }
    return Padding(
      padding: 2.insetH,
      child: ReorderableListView.builder(
        scrollController: rulesController,
        itemBuilder: (BuildContext context, int index) {
          return buildRuleCard(context, searchRules[index], index);
        },
        itemCount: searchRules.length,
        buildDefaultDragHandles: false,
        proxyDecorator: transparentReorderableProxy,
        onReorderItem: (int oldIndex, int newIndex) {
          final oldIndexRule = widget.rules[oldIndex];
          final newIndexRule = widget.rules[newIndex];
          oldIndexRule.version = DateTime.now().yyyyMMddHHmmss;
          newIndexRule.version = DateTime.now().yyyyMMddHHmmss;
          oldIndexRule.dirty = true;
          newIndexRule.dirty = true;
          setState(() {
            final item = widget.rules.removeAt(oldIndex);
            widget.rules.insert(newIndex, item);
            updateSearchResult();
          });
          widget.onRuleDragged();
        },
      ),
    );
  }

  Widget buildLibsListView() {
    if (searchScriptModules.isEmpty) {
      return CEmpty(text: l10n.emptyData);
    }
    return Padding(
      padding: 2.insetH,
      child: ListView.builder(
        itemBuilder: (BuildContext context, int index) {
          final lib = searchScriptModules[index];
          final isSmallScreen = context.isCompactScreen;
          return ScriptModuleCard(
            scriptModule: lib,
            isActive: !isSmallScreen && lib.moduleName == activeScriptModuleItem?.moduleName && currentTab == .modules,
            onTap: () async {
              final success = await widget.onScriptModuleItemTap(lib);
              if (success) {
                setState(() {
                  activeScriptModuleItem = lib;
                  activeRuleItem = null;
                });
              }
            },
            onDeleteTap: () {
              dialogManager.tips(
                context,
                title: l10n.deleteTips,
                text: l10n.ruleListDeleteModuleConfirm,
                actions: DialogActions(
                  cancel: const DialogAction(),
                  confirm: DialogAction(
                    onPressed: () {
                      widget.onScriptModuleItemRemove(lib);
                    },
                  ),
                ),
              );
            },
          );
        },
        itemCount: searchScriptModules.length,
      ),
    );
  }

  /// 构建脚本页签列表：卡片点击打开详情，删除前确认。
  Widget buildScriptsListView() {
    if (searchScripts.isEmpty) {
      return CEmpty(text: l10n.emptyData);
    }
    final isSmallScreen = context.isCompactScreen;
    return Padding(
      padding: 2.insetH,
      child: ListView.builder(
        controller: scriptsController,
        itemBuilder: (BuildContext context, int index) {
          final script = searchScripts[index];
          return ScriptCard(
            key: ValueKey(script.id),
            script: script,
            isActive: !isSmallScreen &&
                script.id == activeScriptItem?.id &&
                currentTab == .scripts,
            onTap: () async {
              final success = await widget.onScriptItemTap(script);
              if (success) {
                setState(() {
                  activeScriptItem = script;
                  activeRuleItem = null;
                  activeScriptModuleItem = null;
                });
              }
            },
            onDeleteTap: () {
              dialogManager.tips(
                context,
                title: l10n.deleteTips,
                text: l10n.scriptListDeleteConfirm(script.name),
                actions: DialogActions(
                  cancel: const DialogAction(),
                  confirm: DialogAction(
                    onPressed: () {
                      widget.onScriptItemRemove(script);
                    },
                  ),
                ),
              );
            },
            onEnabledChanged: (enabled) {
              return widget.onScriptItemEnabledChanged(script, enabled);
            },
          );
        },
        itemCount: searchScripts.length,
      ),
    );
  }

  /// 普通尺寸的悬浮按钮，带气泡提示。
  Widget _regularFab({
    required VoidCallback? onPressed,
    String? tooltip,
    Widget? child,
    Object? heroTag,
  }) {
    return CTooltip(
      message: tooltip,
      child: FloatingActionButton(
        heroTag: heroTag,
        onPressed: onPressed,
        child: child,
      ),
    );
  }

  /// 小尺寸的悬浮按钮，带气泡提示。
  Widget _smallFab({
    required VoidCallback? onPressed,
    String? tooltip,
    Widget? child,
    Object? heroTag,
  }) {
    return CTooltip(
      message: tooltip,
      child: FloatingActionButton.small(
        heroTag: heroTag,
        onPressed: onPressed,
        child: child,
      ),
    );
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
    final fabButtonFun = isSmallScreen ? _regularFab : _smallFab;
    double distance = isSmallScreen && multiSelectMode ? 145 : 100;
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
                fabButtonFun(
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
              //   fabButtonFun(
              //     heroTag: "$tag.import",
              //     onPressed: () {},
              //     tooltip: l10n.import,
              //     child: const Icon(MdiIcons.import),
              //   ),
              // if (multiSelectMode)
              //   fabButtonFun(
              //     heroTag: "$tag.output",
              //     onPressed: () {},
              //     tooltip: l10n.output,
              //     child: const Icon(MdiIcons.export),
              //   ),
              if (multiSelectMode)
                fabButtonFun(
                  heroTag: '$tag.remove',
                  onPressed: _deleteSelectedRules,
                  tooltip: '${l10n.delete} ($selectionDeleteShortcutLabel)',
                  child: const Icon(Icons.delete),
                ),
              if (!multiSelectMode)
                fabButtonFun(
                  heroTag: '$tag.add',
                  onPressed: () {
                    final controller = controllers[tabController.index];
                    if (isRulesTab) {
                      final idGenerator = ref.read(idProvider);
                      var newRule = RuleItem(
                        id: idGenerator.nextId(),
                        version: DateTime.now().yyyyMMddHHmmss,
                        name: 'Rule${widget.rules.length + 1}',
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
                        order: widget.rules.length + 1,
                        isNewData: true,
                      );
                      widget.onRuleItemAdd(newRule);
                    } else if (currentTab == .modules) {
                      //ScriptModule
                      var newScriptModule = ScriptModule(
                        moduleName: 'Module${widget.scriptModules.length + 1}',
                        displayName: 'Module${widget.scriptModules.length + 1}',
                        language: .lua,
                        source: '',
                        version: 0,
                      );
                      // 新建状态由 ScriptModule 扩展保存，避免污染数据库字段。
                      newScriptModule.isNewData = true;
                      widget.onScriptModuleItemAdd(newScriptModule);
                    } else {
                      // ScriptItem 草稿
                      final idGenerator = ref.read(idProvider);
                      final draft = ScriptItem(
                        id: idGenerator.nextId(),
                        name: l10n.scriptDefaultName((widget.scripts.length + 1).toString()),
                        description: '',
                        supportedTypes: {HistoryContentType.text},
                        scriptContent: scriptTemplateLua,
                        enabled: false,
                        order: widget.scripts.length + 1,
                        version: 0,
                        isNewData: true,
                      );
                      widget.onScriptItemAdd(draft);
                    }
                    //controller 只会attach到当前的tab
                    WidgetsBinding.instance.addPostFrameCallback((_) {
                      if (!controller.hasClients) {
                        logger.debug(
                          tag,
                          '$currentTab scroller controller not clients',
                        );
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
                  },
                  tooltip: l10n.add,
                  child: const Icon(Icons.add),
                ),
              if (multiSelectMode)
                fabButtonFun(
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
