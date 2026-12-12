import 'package:clipshare/core/database/tables/history.dart';
import 'package:clipshare/features/history/enums/history_card_menu_action.dart';
import 'package:clipshare/features/history/widgets/app_icon.dart';
import 'package:clipshare/features/history/widgets/card/history_tag_row.dart';
import 'package:clipshare/features/history/widgets/history_drawer_content.dart';
import 'package:clipshare/features/history/widgets/history_menu.dart';
import 'package:clipshare/l10n/l10n.dart';
import 'package:clipshare_ui/clipshare_ui.dart';
import 'package:material_ui/material_ui.dart';

/// 小屏历史详情底部面板：首行为来源图标、标签与「更多」动作入口，其下展示全内容。
class HistoryDetailSheet extends StatefulWidget {
  /// 面板的最大宽度：面板打开期间窗口变宽时限宽并在宿主内居中。
  static const double _maxWidth = 640;

  const HistoryDetailSheet({
    super.key,
    required this.history,
    required this.open,
    required this.onClose,
    required this.onMenuSelected,
  });

  final History history;
  final bool open;
  final VoidCallback? onClose;

  /// 「更多」菜单动作回调，与卡片右键菜单共用处理入口；
  /// 返回更新后的记录时面板同步刷新，如置顶取反。
  final Future<History?> Function(
    HistoryCardMenuAction action,
    History history,
  ) onMenuSelected;

  @override
  State<HistoryDetailSheet> createState() => _HistoryDetailSheetState();
}

class _HistoryDetailSheetState extends State<HistoryDetailSheet> {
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
    final largeText = HistoryDrawerContentView.isLargeText(_history);
    final contentView = HistoryDrawerContentView(
      history: _history,
      filePathSelectable: true,
      detailMode: true,
      scrollable: largeText,
    );
    return CSheet(
      open: widget.open,
      onClose: widget.onClose,
      maxWidth: HistoryDetailSheet._maxWidth,
      // 大文本组件自带滚动，需要面板让出有界高度
      scrollable: !largeText,
      child: Padding(
        padding: EdgeInsets.fromLTRB(sp.sp4, sp.sp2, sp.sp4, sp.sp5),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _buildHead(context),
            SizedBox(height: sp.sp3),
            // 大文本占满剩余高度自行滚动，其余内容随面板整体滚动
            if (largeText) Expanded(child: contentView) else contentView,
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
    showHistoryMenu(context, _moreButtonKey, _history, _onMenuSelected);
  }

  /// 执行菜单动作，并用返回的记录刷新面板快照。
  Future<void> _onMenuSelected(HistoryCardMenuAction action) async {
    final updated = await widget.onMenuSelected(action, _history);
    if (updated != null && mounted) {
      setState(() => _history = updated);
    }
  }
}
