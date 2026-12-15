import 'package:clipshare/core/database/app_database.dart';
import 'package:clipshare/core/database/extensions/history_extension.dart';
import 'package:clipshare/core/extensions/history_data_extension.dart';
import 'package:clipshare/features/history/enums/history_card_menu_action.dart';
import 'package:clipshare/l10n/l10n.dart';
import 'package:clipshare/shared/extensions/context_extension.dart';
import 'package:clipshare_ui/clipshare_ui.dart';
import 'package:material_ui/material_ui.dart';

/// 历史记录菜单的模式选项：搜索态可定位，定位态可返回搜索结果。
class HistoryMenuOptions {
  final bool showLocate;
  final bool showReturnToSearch;

  const HistoryMenuOptions({
    this.showLocate = false,
    this.showReturnToSearch = false,
  });
}

/// 历史记录的操作菜单项，卡片右键菜单与详情面板的「更多」入口共用同一份清单。
///
/// [history] 决定各项文案与是否展示，如置顶状态、可复制与可修改条件；
/// [onSelected] 接收被点选的动作。修改内容与分词依赖页面路由，弹窗窗口
/// 没有 GoRouter，按 [context] 所在窗口隐藏这两项。
List<CMenuEntry> buildHistoryMenuEntries(
  BuildContext context,
  History history,
  ValueChanged<HistoryCardMenuAction> onSelected, {
  HistoryMenuOptions options = const HistoryMenuOptions(),
}) {
  final isMainWindow = context.isMainWindow;
  return [
    if (options.showLocate)
      CMenuEntry.item(
        label: l10n.historyLocateAction,
        icon: const Icon(Icons.my_location_rounded),
        onTap: () => onSelected(.locate),
      ),
    if (options.showReturnToSearch)
      CMenuEntry.item(
        label: l10n.historyReturnToSearch,
        icon: const Icon(Icons.arrow_back_rounded),
        onTap: () => onSelected(.returnToSearch),
      ),
    CMenuEntry.item(
      label: history.top ? l10n.cancelTopUp : l10n.topUp,
      icon: Icon(history.top ? Icons.push_pin : Icons.push_pin_outlined),
      onTap: () => onSelected(.top),
    ),
    if (isMainWindow && history.isText)
      CMenuEntry.item(
        label: l10n.segmentWords,
        icon: const Icon(Icons.grain),
        onTap: () => onSelected(.segment),
      ),
    if (history.canCopy)
      CMenuEntry.item(
        label: l10n.copyContent,
        icon: const Icon(Icons.copy),
        onTap: () => onSelected(.copy),
      ),
    if (!history.isFile)
      CMenuEntry.item(
        label: history.sync ? l10n.resyncRecord : l10n.syncRecord,
        icon: const Icon(Icons.sync),
        onTap: () => onSelected(.resync),
      ),
    if (history.isFile || history.isImage)
      CMenuEntry.item(
        label: l10n.openFile,
        icon: const Icon(Icons.file_open),
        onTap: () => onSelected(.openFile),
      ),
    if (history.isFile || history.isImage)
      CMenuEntry.item(
        label: l10n.openFileFolder,
        icon: const Icon(Icons.folder),
        onTap: () => onSelected(.openFileFolder),
      ),
    CMenuEntry.item(
      label: l10n.tagsManagement,
      icon: const Icon(Icons.tag),
      onTap: () => onSelected(.tagManager),
    ),
    if (isMainWindow && history.canModifyContent)
      CMenuEntry.item(
        label: l10n.modifyContent,
        icon: const Icon(Icons.edit_note),
        onTap: () => onSelected(.modify),
      ),
    CMenuEntry.item(
      label: l10n.delete,
      icon: const Icon(Icons.delete_outline),
      danger: true,
      onTap: () => onSelected(.delete),
    ),
  ];
}

/// 在 [anchorKey] 对应控件旁弹出历史记录操作菜单：右缘对齐，下方放不下时向上展开。
///
/// 遮罩拦截点击，点菜单外的空白只收起菜单，不会连带关闭菜单下方的面板或抽屉。
void showHistoryMenu(
  BuildContext context,
  GlobalKey anchorKey,
  History history,
  ValueChanged<HistoryCardMenuAction> onSelected, {
  HistoryMenuOptions options = const HistoryMenuOptions(),
}) {
  final anchorBox = anchorKey.currentContext?.findRenderObject() as RenderBox?;
  if (anchorBox == null) {
    return;
  }
  CContextMenuPanel.show(
    context,
    anchorRect: anchorBox.localToGlobal(Offset.zero) & anchorBox.size,
    minWidth: 0,
    barrierHitTestBehavior: HitTestBehavior.opaque,
    entries: buildHistoryMenuEntries(context, history, onSelected, options: options),
  );
}
