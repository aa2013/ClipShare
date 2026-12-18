import 'dart:async';

import 'package:clipshare/features/history/models/history_script_run_state.dart';
import 'package:clipshare/features/home/providers/home_page_index_provider.dart';
import 'package:clipshare/features/rules/providers/rules_page_tab_provider.dart';
import 'package:clipshare/l10n/l10n.dart';
import 'package:clipshare/routing/app_routes.dart';
import 'package:clipshare/shared/extensions/context_extension.dart';
import 'package:clipshare/shared/utils/toast.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

/// 按脚本执行结果展示统一提示。
void showHistoryScriptRunFeedback(
  BuildContext context,
  HistoryScriptRunOutcome outcome,
) {
  switch (outcome.status) {
    case .saved:
      toast.success(context, l10n.scriptSaved);
      break;
    case .temporary:
      toast.success(context, l10n.scriptAppliedTemp);
      break;
    case .unchanged:
      toast.info(context, l10n.scriptNoChanges);
      break;
    case .cancelled:
    case .busy:
      break;
    case .failed:
      final message = outcome.errorMessage ?? l10n.scriptInvalidResult;
      toast.error(context, l10n.scriptExecFailed(message));
      break;
  }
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
