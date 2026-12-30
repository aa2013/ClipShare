import 'dart:async';

import 'package:clipshare/core/constants/platform_constants.dart';
import 'package:clipshare/core/database/extensions/history_extension.dart';
import 'package:clipshare/core/database/tables/history.dart';
import 'package:clipshare/features/history/enums/history_card_menu_action.dart';
import 'package:clipshare/features/history/providers/history_script_override_provider.dart';
import 'package:clipshare/features/history/utils/history_script_ui.dart';
import 'package:clipshare/features/history/widgets/app_icon.dart';
import 'package:clipshare/features/history/widgets/card/history_tag_row.dart';
import 'package:clipshare/features/history/widgets/clipboard_source_head.dart';
import 'package:clipshare/features/history/widgets/history_drawer_content.dart';
import 'package:clipshare/features/history/widgets/history_menu.dart';
import 'package:clipshare/features/history/widgets/history_ocr_indicator.dart';
import 'package:clipshare/l10n/l10n.dart';
import 'package:clipshare/shared/utils/log.dart';
import 'package:clipshare_ui/clipshare_ui.dart';
import 'package:drift/drift.dart' show Value;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';

/// 小屏历史详情底部面板：首行为来源入口、标签、文件分享与「更多」动作入口，其下展示全内容。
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
  static const tag = 'HistoryDetailSheet';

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

  /// 首行：来源入口、标签、文件分享与「更多」固定在行末不被挤压。
  Widget _buildHead(BuildContext context) {
    final sp = context.cSpacings;
    final source = _history.source;
    final Widget sourceEntry;
    if (source == null) {
      sourceEntry = CButton(
        size: .sm,
        leading: const Icon(Icons.add),
        label: l10n.source,
        onPressed: () {
          unawaited(pickHistorySource(context, ref, _history, onAdded: _onSourceAdded));
        },
      );
    } else {
      sourceEntry = AppIcon(appId: source, iconSize: sp.iconSm);
    }
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: HistoryTagRow(
            hisId: _history.id,
            wrap: true,
            showAddButton: true,
            leading: sourceEntry,
          ),
        ),
        if (_history.isFile && isMobile) ...[
          SizedBox(width: sp.sp2),
          CIconButton(
            size: .sm,
            tooltip: l10n.shareFile,
            icon: const Icon(Icons.share),
            onPressed: _shareFile,
          ),
        ],
        SizedBox(width: sp.sp2),
        // 图片记录识别期间在「更多」左侧给出进度提示
        if (_history.isImage) ...[
          SizedBox(
            height: context.cControls.iconButtonSm,
            child: Center(child: HistoryOcrIndicator(historyId: _history.id)),
          ),
          SizedBox(width: sp.sp2),
        ],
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

  /// 来源新增后同步面板快照。
  void _onSourceAdded(String appId) {
    if (!mounted) {
      return;
    }
    setState(() => _history = _history.copyWith(source: Value(appId)));
  }

  /// 来源清除后同步面板快照。
  void _onSourceDeleted() {
    if (!mounted) {
      return;
    }
    setState(() => _history = _history.copyWith(source: const Value<String?>(null)));
  }

  /// 分享文件记录对应的本地文件。
  Future<void> _shareFile() async {
    try {
      await Share.shareXFiles([XFile(_history.content)], text: l10n.shareFile);
    } catch (err, stack) {
      logger.error(tag, err, stack);
    }
  }

  /// 「更多」菜单锚定在按钮上，与卡片右键菜单共用同一份菜单项。
  void _showMoreMenu() {
    showHistoryMenuForHistory(
      context,
      ref,
      _history,
      anchorKey: _moreButtonKey,
      onSelected: _onMenuSelected,
      options: widget.menuOptions,
      onSaved: (updated) {
        if (!mounted) {
          return;
        }
        setState(() => _history = updated);
      },
      onManageScripts: _onManageScripts,
    );
  }

  /// 关闭底部面板后进入脚本管理。
  void _onManageScripts() {
    widget.onClose?.call();
    openScriptsManagement(context, ref);
  }

  /// 执行菜单动作，并用返回的记录刷新面板快照。
  Future<void> _onMenuSelected(HistoryCardMenuAction action) async {
    if (action == .clearSource) {
      unawaited(confirmClearHistorySource(context, ref, _history, onDeleted: _onSourceDeleted));
      return;
    }
    final updated = await widget.onMenuSelected(action, _history);
    if (updated != null && mounted) {
      setState(() => _history = updated);
    }
  }
}
