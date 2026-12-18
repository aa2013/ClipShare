import 'package:clipshare/core/database/tables/history.dart';
import 'package:clipshare/core/services/script/script_provider.dart';
import 'package:clipshare/features/history/enums/history_card_menu_action.dart';
import 'package:clipshare/features/history/providers/history_script_execution_provider.dart';
import 'package:clipshare/features/history/providers/history_script_override_provider.dart';
import 'package:clipshare/features/history/utils/history_script_ui.dart';
import 'package:clipshare/features/history/widgets/app_icon.dart';
import 'package:clipshare/features/history/widgets/card/history_tag_row.dart';
import 'package:clipshare/features/history/widgets/history_drawer_content.dart';
import 'package:clipshare/features/history/widgets/history_menu.dart';
import 'package:clipshare/l10n/l10n.dart';
import 'package:clipshare/shared/models/script/script_item.dart';
import 'package:clipshare_ui/clipshare_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// 小屏历史详情底部面板：首行为来源图标、标签与「更多」动作入口，其下展示全内容。
class HistoryDetailSheet extends ConsumerStatefulWidget {
  /// 面板的最大宽度：面板打开期间窗口变宽时限宽并在宿主内居中。
  static const double _maxWidth = 640;

  const HistoryDetailSheet({
    super.key,
    required this.history,
    required this.open,
    required this.onClose,
    required this.onMenuSelected,
    this.menuOptions = const HistoryMenuOptions(),
  });

  final History history;
  final bool open;
  final VoidCallback? onClose;

  /// 「更多」菜单的动作模式选项。
  final HistoryMenuOptions menuOptions;

  /// 「更多」菜单动作回调，与卡片右键菜单共用处理入口；
  /// 返回更新后的记录时面板同步刷新，如置顶取反。
  final Future<History?> Function(
    HistoryCardMenuAction action,
    History history,
  ) onMenuSelected;

  @override
  ConsumerState<HistoryDetailSheet> createState() => _HistoryDetailSheetState();
}

class _HistoryDetailSheetState extends ConsumerState<HistoryDetailSheet> {
  /// 面板展示用快照，仅随面板内触发的动作更新。
  late History _history;

  final _moreButtonKey = GlobalKey();

  @override
  void initState() {
    super.initState();
    _history = widget.history;
  }

  @override
  Widget build(BuildContext context) {
    final sp = context.cSpacings;
    final override = ref.watch(
      historyScriptOverridesProvider.select((map) => map[_history.id]),
    );
    final displayHistory = applyHistoryScriptOverride(_history, override);
    final contentView = HistoryDrawerContentView(
      history: displayHistory,
      filePathSelectable: true,
      detailMode: true,
    );
    return CSheet(
      open: widget.open,
      onClose: widget.onClose,
      maxWidth: HistoryDetailSheet._maxWidth,
      scrollable: false,
      child: Padding(
        padding: EdgeInsets.fromLTRB(sp.sp4, sp.sp2, sp.sp4, sp.sp5),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _buildHead(context),
            SizedBox(height: sp.sp3),
            // 正文随内容撑高，超出面板剩余高度时自行滚动，首行始终固定
            Flexible(child: contentView),
          ],
        ),
      ),
    );
  }

  /// 首行：来源图标与标签自由换行，「更多」固定在行末不被挤压。
  ///
  /// 来源仅在有值时以图标展示，名称走气泡提示；无来源不占位。
  Widget _buildHead(BuildContext context) {
    final sp = context.cSpacings;
    final source = _history.source;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: HistoryTagRow(
            hisId: _history.id,
            wrap: true,
            showAddButton: true,
            leading: source == null
                ? null
                : AppIcon(appId: source, iconSize: sp.iconSm),
          ),
        ),
        SizedBox(width: sp.sp2),
        CIconButton(
          key: _moreButtonKey,
          size: .sm,
          tooltip: l10n.more,
          icon: const Icon(Icons.more_horiz),
          onPressed: _showMoreMenu,
        ),
      ],
    );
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

  /// 在底部面板内执行脚本；写回成功后同步本面板快照，临时结果由覆盖层驱动展示。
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

  /// 关闭底部面板后进入脚本管理。
  void _onManageScripts() {
    widget.onClose?.call();
    openScriptsManagement(context, ref);
  }

  /// 执行菜单动作，并用返回的记录刷新面板快照。
  Future<void> _onMenuSelected(HistoryCardMenuAction action) async {
    final updated = await widget.onMenuSelected(action, _history);
    if (updated != null && mounted) {
      setState(() => _history = updated);
    }
  }
}
