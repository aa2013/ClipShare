import 'package:clipshare/core/database/app_database.dart';
import 'package:clipshare/features/history/providers/history_modify_provider.dart';
import 'package:clipshare/features/history/widgets/history_content_editor.dart';
import 'package:clipshare/l10n/l10n.dart';
import 'package:clipshare/shared/models/dialog_actions.dart';
import 'package:clipshare/shared/utils/dialog.dart';
import 'package:clipshare/shared/utils/toast.dart';
import 'package:clipshare/shared/widgets/app_bar_back_button.dart';
import 'package:clipshare_ui/clipshare_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

/// 修改内容页路由参数，go_router 通过 extra 携带待修改的历史记录。
class ModifyContentRouteArgs {
  final History history;

  const ModifyContentRouteArgs({required this.history});
}

/// 小屏修改内容页：整页编辑文本内容，保存前二次确认，有未保存改动时离开需确认。
///
/// 大屏不走此页，由详情抽屉在内容区直接进入编辑态。
class ModifyContentPage extends ConsumerStatefulWidget {
  final History history;

  const ModifyContentPage({
    super.key,
    required this.history,
  });

  @override
  ConsumerState<ModifyContentPage> createState() {
    return _ModifyContentPageState();
  }
}

class _ModifyContentPageState extends ConsumerState<ModifyContentPage> {
  final editController = TextEditingController();

  /// 内容相对原文是否有改动，决定保存按钮是否可用与离开是否需要确认。
  var _changed = false;

  @override
  void initState() {
    super.initState();
    editController.text = widget.history.content;
    editController.addListener(_onTextChanged);
  }

  @override
  void dispose() {
    editController
      ..removeListener(_onTextChanged)
      ..dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final sp = context.cSpacings;
    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: CAppBar(
        // 经由 maybePop 触发未保存守卫，直接 pop 会绕过它
        leading: AppBarBackButton(
          onPressed: () => Navigator.maybePop(context),
        ),
        icon: const Icon(Icons.edit_note),
        title: l10n.modifyContent,
      ),
      body: PopScope(
        canPop: !_changed,
        onPopInvokedWithResult: (bool didPop, dynamic result) {
          if (didPop) {
            return;
          }
          _confirmDiscard();
        },
        child: SafeArea(
          child: Padding(
            padding: EdgeInsets.fromLTRB(sp.sp4, sp.sp2, sp.sp4, sp.sp3),
            child: Column(
              children: [
                Expanded(
                  child: HistoryContentEditor(controller: editController),
                ),
                SizedBox(height: sp.sp3),
                _buildActions(context),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// 底部操作栏：取消离开页面，保存仅在内容有改动时可用。
  Widget _buildActions(BuildContext context) {
    final sp = context.cSpacings;
    return Row(
      mainAxisAlignment: MainAxisAlignment.end,
      children: [
        CButton(
          tone: .plain,
          label: l10n.dialogCancelText,
          onPressed: () => Navigator.maybePop(context),
        ),
        SizedBox(width: sp.sp2),
        CButton(
          label: l10n.save,
          onPressed: _changed ? _requestSave : null,
        ),
      ],
    );
  }

  /// 改动状态翻转时刷新保存按钮与离开守卫。
  void _onTextChanged() {
    final changed = editController.text != widget.history.content;
    if (changed == _changed) {
      return;
    }
    setState(() => _changed = changed);
  }

  /// 离开前确认：放弃未保存的改动。
  void _confirmDiscard() {
    dialogManager.tips(
      context,
      text: l10n.unsavedTips,
      actions: DialogActions(
        cancel: const DialogAction(),
        confirm: DialogAction(
          onPressed: () => context.pop(),
        ),
      ),
    );
  }

  /// 保存前二次确认。
  void _requestSave() {
    dialogManager.tips(
      context,
      text: l10n.confirmModifyContent,
      actions: DialogActions(
        confirm: DialogAction(
          onPressed: _confirmModify,
        ),
        cancel: const DialogAction(),
      ),
    );
  }

  /// 写入新内容，成功后提示并返回上一页。
  Future<void> _confirmModify() async {
    final content = editController.text;
    final notifier = ref.read(historyModifyProvider.notifier);
    final updated = await notifier.modifyContent(widget.history, content);
    if (!mounted) {
      return;
    }
    if (updated == null) {
      toast.error(context, l10n.updateFailed);
      return;
    }
    toast.success(context, l10n.updateSuccess);
    // 内容已保存，直接退出不再经过未保存守卫
    Navigator.pop(context);
  }
}
