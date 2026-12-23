import 'package:clipshare/l10n/l10n.dart';
import 'package:clipshare/shared/extensions/string_extension.dart';
import 'package:clipshare/shared/models/dialog_actions.dart';
import 'package:clipshare/shared/utils/dialog.dart';
import 'package:material_ui/material_ui.dart';

/// 判断搜索词是否命中任一字段；空搜索词视为全部命中。
bool ruleListMatchesSearch(String query, Iterable<String> fields) {
  if (query.isNullOrEmpty) {
    return true;
  }
  return fields.any((field) => field.containsIgnoreCase(query));
}

/// 弹出规则列表删除确认弹窗，确认后执行 [onConfirm]。
void showRuleListDeleteConfirm(BuildContext context, {required String text, required VoidCallback onConfirm}) {
  dialogManager.tips(
    context,
    title: l10n.deleteTips,
    text: text,
    actions: DialogActions(
      cancel: const DialogAction(),
      confirm: DialogAction(onPressed: onConfirm),
    ),
  );
}
