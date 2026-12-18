import 'dart:async';

import 'package:clipshare/core/constants/app_constants.dart';
import 'package:clipshare/core/database/extensions/history_extension.dart';
import 'package:clipshare/core/database/tables/device.dart';
import 'package:clipshare/core/database/tables/history.dart';
import 'package:clipshare/core/services/device/device_provider.dart';
import 'package:clipshare/core/services/script/script_provider.dart';
import 'package:clipshare/features/history/enums/history_card_menu_action.dart';
import 'package:clipshare/features/history/providers/history_modify_provider.dart';
import 'package:clipshare/features/history/providers/history_script_execution_provider.dart';
import 'package:clipshare/features/history/providers/history_script_override_provider.dart';
import 'package:clipshare/features/history/utils/history_script_ui.dart';
import 'package:clipshare/features/history/widgets/card/history_tag_row.dart';
import 'package:clipshare/features/history/widgets/clipboard_source_head.dart';
import 'package:clipshare/features/history/widgets/history_content_editor.dart';
import 'package:clipshare/features/history/widgets/history_drawer_content.dart';
import 'package:clipshare/features/history/widgets/history_menu.dart';
import 'package:clipshare/features/home/providers/drawer_provider.dart';
import 'package:clipshare/l10n/l10n.dart';
import 'package:clipshare/shared/extensions/context_extension.dart';
import 'package:clipshare/shared/models/dialog_actions.dart';
import 'package:clipshare/shared/models/script/script_item.dart';
import 'package:clipshare/shared/utils/consumer_wrapper.dart';
import 'package:clipshare/shared/utils/dialog.dart';
import 'package:clipshare/shared/utils/toast.dart';
import 'package:clipshare/shared/widgets/base/drawer_info_row.dart';
import 'package:clipshare_ui/clipshare_ui.dart';
import 'package:drift/drift.dart' show Value;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

class ClipboardDetailDrawer extends ConsumerStatefulWidget {
  final History history;
  final bool modifyMode;

  /// 「更多」菜单的动作模式选项。
  final HistoryMenuOptions menuOptions;

  /// 「更多」菜单动作回调，与卡片右键菜单共用处理入口；
  /// 返回更新后的记录时抽屉同步刷新，如置顶取反。
  final Future<History?> Function(
    HistoryCardMenuAction action,
    History history,
  ) onMenuSelected;

  const ClipboardDetailDrawer({
    super.key,
    required this.history,
    required this.onMenuSelected,
    this.modifyMode = false,
    this.menuOptions = const HistoryMenuOptions(),
  });

  @override
  ConsumerState<ClipboardDetailDrawer> createState() {
    return _ClipboardDetailDrawerState();
  }
}

class _ClipboardDetailDrawerState extends ConsumerState<ClipboardDetailDrawer> {
  bool _editing = false;
  final editController = TextEditingController();

  /// 展示态使用的历史记录快照。
  ///
  /// 抽屉 widget 实例由 push 时创建并缓存在 MultiDrawerController 栈中，
  /// 不会随 historiesProvider 刷新而重建，保存修改后需手动同步此快照，
  /// 否则 Content/sizeText 等仍渲染旧值。
  late History _history;

  final _moreButtonKey = GlobalKey();

  @override
  void initState() {
    super.initState();
    _history = widget.history;
    _editing = widget.modifyMode && _history.canModifyContent;
    editController.text = widget.history.content;
  }

  @override
  void dispose() {
    editController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final drawer = ref.watch(drawerProvider);
    final drawerWidth = drawer.width;
    final wide = drawerWidth > defaultDrawerWidth;
    final fullPageWidth = context.screenWidth * wideDrawerWidthRatio;
    final sp = context.cSpacings;
    final override = ref.watch(
      historyScriptOverridesProvider.select((map) => map[_history.id]),
    );
    final displayHistory = applyHistoryScriptOverride(_history, override);
    return CDrawerPanel(
      title: l10n.clipboardContent,
      closeTooltip: l10n.close,
      onClose: () {
        drawer.controller.popWithAnimation();
      },
      footer: _buildFooter(context, wide, fullPageWidth),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ClipboardSourceHead(
            history: displayHistory,
            onAdded: (appId) {
              // 抽屉使用本地快照渲染，来源新增后需同步快照，否则 header 仍展示旧来源
              setState(() {
                _history = _history.copyWith(
                  source: Value(appId),
                );
              });
            },
            onDeleted: () {
              // 抽屉使用本地快照渲染，来源清除后需同步快照，否则 header 仍展示旧来源
              setState(() {
                _history = _history.copyWith(
                  source: const Value<String?>(null),
                );
              });
            },
          ),
          SizedBox(height: sp.sp5),
          _buildInfoRows(context, displayHistory),
          SizedBox(height: sp.sp5),
          HistoryTagRow(
            hisId: _history.id,
            wrap: true,
            showAddButton: true,
          ),
          SizedBox(height: sp.sp5),
          Expanded(child: _buildContent(context, displayHistory)),
        ],
      ),
    );
  }

  /// 设备 / 时间 / 字数或大小。
  Widget _buildInfoRows(BuildContext context, History history) {
    final theme = context.currentTheme;
    final colors = context.appColors;
    final valueStyle = theme.textTheme.bodyMedium?.copyWith(color: colors.ink);
    return Column(
      children: [
        DrawerInfoRow(
          label: l10n.device,
          value: consumerWrapper(
            (context, ref) => _buildDeviceValue(ref, valueStyle),
          ),
        ),
        DrawerInfoRow(
          label: l10n.time,
          value: Text(history.timeStr, style: valueStyle),
        ),
        DrawerInfoRow(
          label: history.sizeByWords ? l10n.wordCount : l10n.contentSize,
          value: Text(history.sizeText, style: valueStyle),
        ),
      ],
    );
  }

  /// 来源设备名称。
  Widget _buildDeviceValue(
    WidgetRef ref,
    TextStyle? style,
  ) {
    final deviceState = ref.watch(deviceProvider).requireValue;
    return Text(
      deviceState.getStoredName(_history.devId) ?? unknownDeviceName,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      textAlign: TextAlign.right,
      style: style,
    );
  }

  /// 底栏：展示态为展开/收起、修改内容与「更多」；编辑态为取消/保存。
  Widget _buildFooter(
    BuildContext context,
    bool wide,
    double fullPageWidth,
  ) {
    if (_editing) {
      final sp = context.cSpacings;
      return Row(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          CButton(
            tone: .plain,
            label: l10n.dialogCancelText,
            onPressed: _cancelEdit,
          ),
          SizedBox(width: sp.sp2),
          CButton(
            label: l10n.save,
            onPressed: _requestSave,
          ),
        ],
      );
    }
    final drawerNotifier = ref.read(drawerProvider.notifier);
    return Row(
      children: [
        CIconButton(
          tooltip: wide ? l10n.fold : l10n.unfold,
          onPressed: () {
            drawerNotifier.resetWidth(
              wide ? defaultDrawerWidth : fullPageWidth,
            );
          },
          icon: Icon(
            wide ? Icons.keyboard_double_arrow_right : Icons.keyboard_double_arrow_left,
          ),
        ),
        const Spacer(),
        if (_history.canModifyContent)
          CIconButton(
            tooltip: l10n.modifyContent,
            onPressed: _beginEdit,
            icon: const Icon(Icons.edit),
          ),
        // 「更多」收拢卡片右键菜单的全部动作
        CIconButton(
          key: _moreButtonKey,
          tooltip: l10n.more,
          onPressed: _showMoreMenu,
          icon: const Icon(Icons.more_horiz),
        ),
      ],
    );
  }

  /// 内容区：编辑态为编辑框，展示态按类型渲染。
  Widget _buildContent(BuildContext context, History history) {
    if (_editing) {
      return HistoryContentEditor(controller: editController);
    }
    return HistoryDrawerContentView(
      history: history,
      filePathSelectable: true,
      detailMode: true,
    );
  }

  void _beginEdit() {
    setState(() {
      editController.text = _history.content;
      _editing = true;
    });
  }

  void _cancelEdit() {
    setState(() {
      editController.text = _history.content;
      _editing = false;
    });
  }

  /// 「更多」菜单锚定在按钮上，与卡片右键菜单共用同一份菜单项。
  void _showMoreMenu() {
    final scripts = ref.read(scriptsProvider).value?.scripts ?? const <ScriptItem>[];
    final running = ref.read(historyScriptExecutionProvider)[_history.id];
    final hasOverride = ref
        .read(historyScriptOverridesProvider)
        .containsKey(_history.id);
    showHistoryMenu(
      context,
      _moreButtonKey,
      _history,
      _onMenuSelected,
      options: widget.menuOptions,
      scripts: scripts,
      runningScript: running,
      hasTemporaryOverride: hasOverride,
      onScriptSelected: _onScriptSelected,
      onManageScripts: _onManageScripts,
      onRevertTemporary: _onRevertTemporary,
    );
  }

  /// 在详情抽屉内执行脚本；写回成功后同步本抽屉快照，临时结果由覆盖层驱动展示。
  Future<void> _onScriptSelected(ScriptItem script) async {
    final execution = ref.read(historyScriptExecutionProvider.notifier);
    final outcome = await execution.run(_history, script);
    if (!mounted) {
      return;
    }
    final updated = outcome.updatedHistory;
    if (outcome.status == .saved && updated != null) {
      setState(() => _history = updated);
    }
    showHistoryScriptRunFeedback(context, outcome);
  }

  /// 还原当前记录的临时脚本结果。
  void _onRevertTemporary() {
    final overrides = ref.read(historyScriptOverridesProvider.notifier);
    overrides.removeOverride(_history.id);
  }

  /// 收起抽屉后进入脚本管理。
  void _onManageScripts() {
    final drawer = ref.read(drawerProvider);
    unawaited(drawer.controller.popWithAnimation());
    openScriptsManagement(context, ref);
  }

  /// 「更多」菜单动作：修改内容在本抽屉内进入编辑态，删除前先收起抽屉；
  /// 其余交给列表的菜单处理入口，返回更新后的记录时刷新抽屉快照。
  Future<void> _onMenuSelected(HistoryCardMenuAction action) async {
    if (action == .modify) {
      _beginEdit();
      return;
    }
    if (action == .delete) {
      final drawer = ref.read(drawerProvider);
      unawaited(drawer.controller.popWithAnimation());
    }
    final updated = await widget.onMenuSelected(action, _history);
    if (updated != null && mounted) {
      setState(() => _history = updated);
    }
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

  ///确认修改内容
  Future<void> _confirmModify() async {
    final notifier = ref.read(historyModifyProvider.notifier);
    final updated = await notifier.modifyContent(_history, editController.text);
    if (!mounted) {
      return;
    }
    if (updated == null) {
      toast.error(context, l10n.updateFailed);
      return;
    }
    final overrides = ref.read(historyScriptOverridesProvider.notifier);
    overrides.removeOverride(_history.id);
    setState(() {
      _editing = false;
      _history = updated;
    });
    toast.success(context, l10n.updateSuccess);
  }
}
