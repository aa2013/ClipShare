import 'dart:async';

import 'package:clipshare/core/database/tables/history.dart';
import 'package:clipshare/core/services/script/script_provider.dart';
import 'package:clipshare/features/history/enums/history_card_menu_action.dart';
import 'package:clipshare/features/history/models/history_script_run_state.dart';
import 'package:clipshare/features/history/providers/history_script_execution_provider.dart';
import 'package:clipshare/features/history/providers/history_script_override_provider.dart';
import 'package:clipshare/features/history/widgets/history_menu.dart';
import 'package:clipshare/features/home/providers/home_page_index_provider.dart';
import 'package:clipshare/features/rules/providers/rules_page_tab_provider.dart';
import 'package:clipshare/l10n/l10n.dart';
import 'package:clipshare/routing/app_routes.dart';
import 'package:clipshare/shared/extensions/context_extension.dart';
import 'package:clipshare/shared/models/script/script_item.dart';
import 'package:clipshare/shared/utils/toast.dart';
import 'package:clipshare_ui/clipshare_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

/// 按脚本执行结果展示统一提示；结果为 null 表示跳过执行，不提示。
void showHistoryScriptRunFeedback(
  BuildContext context,
  HistoryScriptRunOutcome? outcome,
) {
  if (outcome == null) {
    return;
  }
  switch (outcome.status) {
    case .success:
      toast.success(context, l10n.scriptExecSuccess);
      break;
    case .failed:
      final message = outcome.errorMessage ?? l10n.scriptInvalidResult;
      toast.error(context, l10n.scriptExecFailed(message));
      break;
  }
}

/// 展示历史记录菜单，统一脚本子菜单的数据读取与默认执行、还原、反馈。
///
/// [anchorKey] 与 [globalPosition] 二选一：前者锚定控件弹出，后者用于右键坐标。
/// [onSaved] 在脚本持久化写回后回调，供抽屉、面板同步本地快照。
void showHistoryMenuForHistory(
  BuildContext context,
  WidgetRef ref,
  History history, {
  required ValueChanged<HistoryCardMenuAction> onSelected,
  GlobalKey? anchorKey,
  Offset? globalPosition,
  HistoryMenuOptions options = const HistoryMenuOptions(),
  ValueChanged<History>? onSaved,
  VoidCallback? onManageScripts,
}) {
  assert(anchorKey != null || globalPosition != null);
  final scripts = ref.read(scriptsProvider).value?.scripts ?? const <ScriptItem>[];
  final running = ref.read(historyScriptExecutionProvider)[history.id];
  final hasOverride = ref.read(historyScriptOverridesProvider).containsKey(history.id);
  final manageScripts = onManageScripts ?? () => openScriptsManagement(context, ref);
  Future<void> onScriptSelected(ScriptItem script) async {
    final execution = ref.read(historyScriptExecutionProvider.notifier);
    final outcome = await execution.run(history, script);
    if (!context.mounted) {
      return;
    }
    final updated = outcome?.updatedHistory;
    if (updated != null) {
      onSaved?.call(updated);
    }
    showHistoryScriptRunFeedback(context, outcome);
  }

  void onRevertTemporary() {
    final overrides = ref.read(historyScriptOverridesProvider.notifier);
    overrides.removeOverride(history.id);
  }

  final entries = buildHistoryMenuEntries(
    context,
    history,
    onSelected,
    options: options,
    scripts: scripts,
    runningScript: running,
    hasTemporaryOverride: hasOverride,
    onScriptSelected: onScriptSelected,
    onManageScripts: manageScripts,
    onRevertTemporary: onRevertTemporary,
  );
  if (globalPosition != null) {
    CContextMenuPanel.show(
      context,
      globalPosition: globalPosition,
      entries: entries,
    );
    return;
  }
  final anchorBox = anchorKey!.currentContext?.findRenderObject() as RenderBox?;
  if (anchorBox == null) {
    return;
  }
  CContextMenuPanel.show(
    context,
    anchorRect: anchorBox.localToGlobal(Offset.zero) & anchorBox.size,
    minWidth: 0,
    barrierHitTestBehavior: HitTestBehavior.opaque,
    entries: entries,
  );
}

/// 打开脚本管理：宽屏主窗口直接切入规则页脚本页签，其余场景压入规则页路由。
void openScriptsManagement(BuildContext context, WidgetRef ref) {
  final tabNotifier = ref.read(rulesPageTabProvider.notifier);
  tabNotifier.set(.scripts);
  if (context.isMainWindow && !context.isCompactScreen) {
    final pageIndexNotifier = ref.read(homePageIndexProvider.notifier);
    pageIndexNotifier.set(rulesPageIndex);
    return;
  }
  unawaited(context.pushNamed(AppRoutes.rules.name));
}
