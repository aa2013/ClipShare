import 'dart:async';

import 'package:clipshare/core/database/tables/operation_record.dart';
import 'package:clipshare/core/database/tables/script_module.dart';
import 'package:clipshare/core/extensions/ref_extension.dart';
import 'package:clipshare/core/runtime/snowflake/id_provider.dart';
import 'package:clipshare/core/services/device/local_device_info_provider.dart';
import 'package:clipshare/core/services/rules/rules_provider.dart';
import 'package:clipshare/core/services/script/script_provider.dart';
import 'package:clipshare/core/services/transport/message_sync/sync_push_provider.dart';
import 'package:clipshare/features/rules/pages/rule_list_view.dart';
import 'package:clipshare/features/rules/pages/script_detail.dart';
import 'package:clipshare/features/rules/pages/script_module_detail.dart';
import 'package:clipshare/features/rules/providers/rules_page_tab_provider.dart';
import 'package:clipshare/l10n/l10n.dart';
import 'package:clipshare/routing/app_routes.dart';
import 'package:clipshare/shared/extensions/context_extension.dart';
import 'package:clipshare/shared/extensions/number_extension.dart';
import 'package:clipshare/shared/models/dialog_actions.dart';
import 'package:clipshare/shared/models/rule/rule_item.dart';
import 'package:clipshare/shared/models/script/script_item.dart';
import 'package:clipshare/shared/utils/consumer_wrapper.dart';
import 'package:clipshare/shared/utils/dialog.dart';
import 'package:clipshare/shared/utils/toast.dart';
import 'package:clipshare/shared/widgets/app_bar_back_button.dart';
import 'package:clipshare_ui/clipshare_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'rule_detail.dart';

class RulesPage extends ConsumerWidget {
  static const tag = 'RulesPage';

  const RulesPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (context.isCompactScreen) {
      return Scaffold(
        backgroundColor: Colors.transparent,
        appBar: CAppBar(
          leading: const AppBarBackButton(),
          icon: const Icon(Icons.rule_folder_outlined),
          title: l10n.rulesManagement,
        ),
        body: _buildRuleList(context),
      );
    }
    return Container(
      color: Colors.transparent,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildRuleList(context),
          Expanded(
            child: consumerWrapper((context, ref) {
              final activeTab = ref.watch(rulesPageTabProvider);
              if (activeTab == .scripts) {
                final selectedScript = ref.watch(scriptsProvider.select((asyncValue) {
                  return asyncValue.value?.selectedScript;
                }));
                if (selectedScript != null) {
                  return Padding(
                    padding: 5.insetR,
                    child: const ScriptDetail(),
                  );
                }
                return CEmpty(text: l10n.emptyData);
              }
              if (activeTab == .modules) {
                final selectedLuaModuleItem = ref.watch(rulesExecutorProvider.select((asyncValue) {
                  return asyncValue.value?.selectedLuaModuleItem;
                }));
                if (selectedLuaModuleItem != null) {
                  return Padding(
                    padding: 5.insetR,
                    child: const ScriptModuleDetail(),
                  );
                }
                return CEmpty(text: l10n.emptyData);
              }
              final selectedRuleItem = ref.watch(rulesExecutorProvider.select((asyncValue) {
                return asyncValue.value?.selectedRuleItem;
              }),);
              if (selectedRuleItem != null) {
                return Padding(
                  padding: 5.insetR,
                  child: const RuleDetail(),
                );
              }
              return CEmpty(text: l10n.emptyData);
            }),
          ),
        ],
      ),
    );
  }

  ///返回true则放弃
  Future<bool> _abortAskDialog(BuildContext context, WidgetRef ref) async {
    var abort = false;
    final rules = ref.read(rulesExecutorProvider).requireValue;
    final scriptsChanged = ref.read(scriptsProvider).value?.activeItemChanged ?? false;
    if (rules.activeItemChanged || scriptsChanged) {
      DialogController? dialog;
      dialog = await dialogManager.tips(
        context,
        autoDismiss: false,
        text: l10n.rulesPageUnsavedChangesConfirm,
        actions: DialogActions(
          cancel: DialogAction(onPressed: () {
            abort = true;
            dialog?.close();
          }),
          confirm: DialogAction(onPressed: () {
            dialog?.close();
          }),
        ),
      );
      await dialog?.future;
    }
    return abort;
  }

  Widget _buildRuleList(BuildContext context) {
    final listView = Consumer(builder: (context, ref, child) {
      final ruleState = ref.watch(rulesExecutorProvider).requireValue;
      final rulesExecutor = ref.watch(rulesExecutorProvider.notifier);
      final scriptState = ref.watch(scriptsProvider).value;
      final scriptsNotifier = ref.watch(scriptsProvider.notifier);
      final scripts = scriptState?.scripts ?? const <ScriptItem>[];

      final snowflake = ref.read(idProvider);
      final baseDevInfo = ref.read(localDeviceInfoProvider).requireValue.baseDeviceInfo;

      final ruleDao = ref.ruleDao;
      final scriptModuleDao = ref.scriptModuleDao;
      final opRecordDao = ref.operationRecordDao;
      final syncPushNotifier = ref.read(syncPushProvider.notifier);

      return RuleListView(
        rules: ruleState.rules,
        scriptModules: ruleState.scriptModules,
        scripts: scripts,
        activeLuaModuleItem: ruleState.selectedLuaModuleItem,
        activeRuleItem: ruleState.selectedRuleItem,
        activeScriptItem: scriptState?.selectedScript,
        disableRulesDrag: ruleState.activeItemChanged,
        onRuleDragged: () {
          rulesExecutor.saveRules();
        },
        onRuleItemChanged: (RuleItem item) {
          rulesExecutor.saveRules();
        },
        onRuleItemTap: (RuleItem item) async {
          final isCurrent = item.id == ruleState.selectedRuleItem?.id;
          if (isCurrent && !context.isCompactScreen) {
            return false;
          }
          if (await _abortAskDialog(context, ref)) {
            return false;
          }
          //如果是新规则，直接丢弃
          if (ruleState.selectedRuleItem?.isNewData ?? false) {
            ruleState.rules.removeWhere((e) =>
            e.id == ruleState.selectedRuleItem?.id);
          }
          //如果是新的，直接丢弃
          if (ruleState.selectedLuaModuleItem?.isNewData ?? false) {
            ruleState.scriptModules.removeWhere((e) => e.moduleName == ruleState.selectedLuaModuleItem?.moduleName);
          }
          rulesExecutor.updateSelectedRuleItem(item.copy());
          rulesExecutor.updateSelectedScriptModule(null);
          if (context.mounted && context.isCompactScreen) {
            unawaited(context.pushNamed(AppRoutes.ruleDetail.name));
          }
          return true;
        },
        onRuleItemAdd: (RuleItem newRule) async {
          if (await _abortAskDialog(context, ref)) {
            return;
          }
          //如果是新规则，直接丢弃
          if (ruleState.selectedRuleItem?.isNewData ?? false) {
            ruleState.rules.removeWhere((e) =>
            e.id == ruleState.selectedRuleItem?.id);
          }
          //如果是新的，直接丢弃
          if (ruleState.selectedLuaModuleItem?.isNewData ?? false) {
            ruleState.scriptModules.removeWhere((e) =>
            e.moduleName ==
                ruleState.selectedLuaModuleItem?.moduleName);
          }
          ruleState.rules.add(newRule);
          rulesExecutor.updateSelectedRuleItem(newRule);
          rulesExecutor.updateSelectedScriptModule(null);
          if (context.mounted && context.isCompactScreen) {
            unawaited(context.pushNamed(AppRoutes.ruleDetail.name));
          }
        },
        onRuleItemRemove: (Set<int> ids) async {
          final loading = dialogManager.loading(
            context,
            loadingText: l10n.deleting,
          );
          final ruleStateBeforeRemove = ref.read(rulesExecutorProvider).requireValue;
          final selectedRuleBeforeRemove = ruleStateBeforeRemove.selectedRuleItem;
          final List<RuleItem> items = [];
          ruleState.rules.removeWhere((rule) {
            if (!ids.contains(rule.id)) {
              return false;
            }
            //未保存的直接删除
            if (rule.version <= 0 || rule.isNewData) {
              if (ruleState.selectedRuleItem?.id == rule.id) {
                rulesExecutor.updateSelectedRuleItem(null);
                rulesExecutor.updateActiveItemChanged(false);
              }
              return true;
            }
            //保存过的删除数据库数据
            items.add(rule);
            return true;
          });
          final List<RuleItem> replayItems = [];
          for (var rule in items) {
            final success = ((await ruleDao.remove(rule.id)) ?? 0) > 0;
            if (!success) {
              replayItems.add(rule);
            } else {
              //同步数据
              await opRecordDao.deleteByDataWithCascade(rule.id.toString());
              final opRecord = newOperationRecord(
                snowflake,
                baseDevInfo,
                .rule,
                .delete,
                rule.id,
              );
              await opRecordDao.add(opRecord);
              await syncPushNotifier.pushRecord(opRecord);
            }
          }
          if (replayItems.isNotEmpty) {
            ruleState.rules.addAll(replayItems);
            ruleState.rules.sort();
          }
          await rulesExecutor.saveRules();
          //选中规则随删除消失时，回选列表第一个规则，保持 detail 与列表联动
          final selectedRuleId = selectedRuleBeforeRemove?.id;
          final selectedRuleStillExists = ruleState.rules.any((rule) => rule.id == selectedRuleId);
          if (selectedRuleBeforeRemove != null && !selectedRuleStillExists) {
            final firstRule = ruleState.rules.firstOrNull;
            rulesExecutor.updateSelectedRuleItem(firstRule?.copy());
            rulesExecutor.updateSelectedScriptModule(null);
            rulesExecutor.updateActiveItemChanged(false);
          }
          await loading.close();
          if(context.mounted) {
            toast.success(
              context,
              l10n.deleteSuccess,
            );
          }
        },
        onScriptModuleItemTap: (ScriptModule item) async {
          final isCurrent = item.moduleName == ruleState.selectedLuaModuleItem?.moduleName;
          if (isCurrent && !context.isCompactScreen) {
            return false;
          }
          if (await _abortAskDialog(context, ref)) {
            return false;
          }
          //如果是新规则，直接丢弃
          if (ruleState.selectedRuleItem?.isNewData ?? false) {
            ruleState.rules.removeWhere((e) =>
            e.id == ruleState.selectedRuleItem?.id);
          }
          //如果是新的，直接丢弃
          if (ruleState.selectedLuaModuleItem?.isNewData ?? false) {
            ruleState.scriptModules.removeWhere((e) =>
            e.moduleName == ruleState.selectedLuaModuleItem?.moduleName);
          }
          rulesExecutor.updateSelectedRuleItem(null);
          rulesExecutor.updateSelectedScriptModule(item.copy());
          if (context.mounted && context.isCompactScreen) {
            unawaited(context.pushNamed(AppRoutes.scriptModuleDetail.name));
          }
          return true;
        },
        onScriptModuleItemAdd: (ScriptModule value) async {
          if (await _abortAskDialog(context, ref)) {
            return;
          }
          //如果是新规则，直接丢弃
          if (ruleState.selectedRuleItem?.isNewData ?? false) {
            ruleState.rules.removeWhere((e) =>
            e.id == ruleState.selectedRuleItem?.id);
          }
          //如果是新的，直接丢弃
          if (ruleState.selectedLuaModuleItem?.isNewData ?? false) {
            ruleState.scriptModules.removeWhere((e) =>
            e.moduleName ==
                ruleState.selectedLuaModuleItem?.moduleName);
          }
          ruleState.scriptModules.add(value);
          rulesExecutor.updateSelectedRuleItem(null);
          rulesExecutor.updateSelectedScriptModule(value);
          if (context.mounted && context.isCompactScreen) {
            unawaited(context.pushNamed(AppRoutes.scriptModuleDetail.name));
          }
        },
        onScriptModuleItemRemove: (ScriptModule lib) async {
          if (lib.isNewData) {
            ruleState.scriptModules.removeWhere((e) =>
            e.moduleName == lib.moduleName);
            toast.success(context, l10n.deleteSuccess);
            //删除的是当前选中模块时，回选列表中第一个模块，保持 detail 与列表联动
            if (lib.moduleName == ruleState.selectedLuaModuleItem?.moduleName) {
              final firstModule = ruleState.scriptModules.firstOrNull;
              rulesExecutor.updateSelectedRuleItem(null);
              rulesExecutor.updateSelectedScriptModule(firstModule?.copy());
              rulesExecutor.updateActiveItemChanged(false);
            } else {
              rulesExecutor.updateSelectedScriptModule(null);
              rulesExecutor.updateActiveItemChanged(false);
            }
            return;
          }
          final result = (await scriptModuleDao.remove(lib.moduleName) ?? 0) >
              0;
          if (result) {
            ruleState.scriptModules.removeWhere((e) =>
            e.moduleName == lib.moduleName);
            //删除的是当前选中模块时，回选列表中第一个模块，保持 detail 与列表联动
            if (lib.moduleName == ruleState.selectedLuaModuleItem?.moduleName) {
              final firstModule = ruleState.scriptModules.firstOrNull;
              rulesExecutor.updateSelectedRuleItem(null);
              rulesExecutor.updateSelectedScriptModule(firstModule?.copy());
              rulesExecutor.updateActiveItemChanged(false);
            }
            //同步数据
            await opRecordDao.deleteByDataWithCascade(lib.moduleName);
            final opRecord = newOperationRecord(
              snowflake,
              baseDevInfo,
              .scriptModule,
              .delete,
              lib.moduleName,
            );
            await opRecordDao.add(opRecord);
            await syncPushNotifier.pushRecord(opRecord);
            if (context.mounted) {
              toast.success(context, l10n.deleteSuccess);
            }
          } else {
            if (context.mounted) {
              toast.error(context, l10n.deletionFailed);
            }
          }
        },
        onScriptItemTap: (ScriptItem item) async {
          final currentState = ref.read(scriptsProvider).value;
          final selected = currentState?.selectedScript;
          final isCurrent = item.id == selected?.id;
          if (isCurrent && !context.isCompactScreen) {
            return false;
          }
          if (await _abortAskDialog(context, ref)) {
            return false;
          }
          if ((selected?.isNewData ?? false) && selected!.id != item.id) {
            scriptsNotifier.discardDraftScript(selected);
          }
          scriptsNotifier.updateActiveItemChanged(false);
          scriptsNotifier.updateSelectedScript(item.copy());
          rulesExecutor.updateSelectedRuleItem(null);
          rulesExecutor.updateSelectedScriptModule(null);
          if (context.mounted && context.isCompactScreen) {
            unawaited(context.pushNamed(AppRoutes.scriptDetail.name));
          }
          return true;
        },
        onScriptItemAdd: (ScriptItem value) async {
          if (await _abortAskDialog(context, ref)) {
            return;
          }
          final selected = ref.read(scriptsProvider).value?.selectedScript;
          if (selected?.isNewData ?? false) {
            scriptsNotifier.discardDraftScript(selected!);
          }
          scriptsNotifier.updateActiveItemChanged(false);
          scriptsNotifier.addDraftScript(value);
          rulesExecutor.updateSelectedRuleItem(null);
          rulesExecutor.updateSelectedScriptModule(null);
          if (context.mounted && context.isCompactScreen) {
            unawaited(context.pushNamed(AppRoutes.scriptDetail.name));
          }
        },
        onScriptItemRemove: (ScriptItem item) async {
          final selected = ref.read(scriptsProvider).value?.selectedScript;
          final success = await scriptsNotifier.deleteScript(item);
          if (!context.mounted) {
            return;
          }
          if (!success) {
            toast.error(context, l10n.deletionFailed);
            return;
          }
          if (selected?.id == item.id) {
            scriptsNotifier.updateActiveItemChanged(false);
          }
          toast.success(context, l10n.deleteSuccess);
        },
        onScriptItemEnabledChanged: (ScriptItem item, bool enabled) async {
          final next = item.copy()..enabled = enabled;
          final validation = next.validate();
          if (validation != null) {
            toast.warn(context, validation);
            return false;
          }
          final success = await scriptsNotifier.saveScript(item, next);
          if (!context.mounted) {
            return success;
          }
          if (!success) {
            toast.error(context, l10n.saveFailed);
            return false;
          }
          return true;
        },
      );
    },);
    if (context.isCompactScreen) {
      return listView;
    }
    return SizedBox(
      width: 250,
      child: listView,
    );
  }
}
