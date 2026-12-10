import 'package:clipshare/features/tags/pages/tag_edit_page.dart';
import 'package:clipshare/features/tags/providers/tag_edit_controller.dart';
import 'package:clipshare/l10n/l10n.dart';
import 'package:clipshare/routing/app_routes.dart';
import 'package:clipshare/shared/extensions/context_extension.dart';
import 'package:clipshare/shared/utils/dialog.dart';
import 'package:clipshare/shared/utils/log.dart';
import 'package:clipshare/shared/utils/toast.dart';
import 'package:clipshare_ui/clipshare_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

/// 选择弹窗自带遮罩与模糊，路由遮罩保持透明避免叠加变暗。
const Color _pickerBarrierColor = Colors.transparent;

const String _tag = 'TagEditEntry';

/// 打开标签编辑入口。
///
/// 小屏下跳转到独立页面；大屏下复用通用选择器弹窗。
Future<void> showTagEdit(BuildContext context, WidgetRef ref, int hisId) async {
  if (context.isCompactScreen) {
    await context.pushNamed(
      AppRoutes.tagEdit.name,
      extra: TagEditRouteArgs(hisId: hisId),
    );
    return;
  }
  await _showTagPicker(context, ref, hisId);
}

/// 大屏标签选择弹窗：平铺多选、搜索创建，确定后按差集保存。
///
/// 弹窗打开期间保持控制器存活，使确定时使用的选中快照与展示一致。
Future<void> _showTagPicker(BuildContext context, WidgetRef ref, int hisId) async {
  final provider = tagEditControllerProvider(hisId);
  final subscription = ref.listenManual(provider, (prev, next) {});
  try {
    final TagEditState state;
    try {
      state = await ref.read(provider.future);
    } catch (err, stack) {
      logger.error(_tag, err, stack);
      if (context.mounted) {
        toast.error(context, l10n.failedToLoad);
      }
      return;
    }
    if (!context.mounted) {
      return;
    }
    // visibleTags 已按“已选中在前、组内名称升序”排序，直接作为选项顺序
    final options = [
      for (final hold in state.visibleTags)
        CPickerOption(
          key: hold.tagName,
          label: '#${hold.tagName}',
        ),
    ];
    late final DialogController dialog;
    dialog = dialogManager.open(
      context,
      CPickerDialog(
        open: true,
        title: l10n.addTag,
        options: options,
        selected: state.selected.toList(),
        creatable: true,
        searchHint: l10n.search,
        emptyText: l10n.noMatch,
        cancelText: l10n.dialogCancelText,
        confirmText: l10n.confirm,
        // 创建入口沿用全宽按钮形态，替换列表内置的创建行
        createActionBuilder: (name, onCreate) => CButton(
          block: true,
          leading: const Icon(Icons.add),
          label: l10n.tagEditPageCrateTagItem(name),
          onPressed: onCreate,
        ),
        // 新建项与现有项一样带 # 前缀
        createdLabelBuilder: (name) => '#$name',
        onCommit: (keys) async {
          final controller = ref.read(provider.notifier);
          return controller.saveSelection(keys.toSet());
        },
        onClose: () => dialog.close(),
      ),
      barrierColor: _pickerBarrierColor,
    );
    await dialog.future;
  } finally {
    subscription.close();
  }
}
