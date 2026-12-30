import 'package:clipshare/core/database/app_database.dart';
import 'package:clipshare/core/database/extensions/history_extension.dart';
import 'package:clipshare/core/extensions/history_data_extension.dart';
import 'package:clipshare/features/history/enums/history_card_menu_action.dart';
import 'package:clipshare/features/history/models/history_script_run_state.dart';
import 'package:clipshare/l10n/l10n.dart';
import 'package:clipshare/shared/enums/history_content_type.dart';
import 'package:clipshare/shared/extensions/context_extension.dart';
import 'package:clipshare/shared/models/script/script_item.dart';
import 'package:clipshare_ui/clipshare_ui.dart';
import 'package:flutter_material_design_icons/flutter_material_design_icons.dart';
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
  List<ScriptItem> scripts = const [],
  HistoryScriptRunInfo? runningScript,
  bool hasTemporaryOverride = false,
  ValueChanged<ScriptItem>? onScriptSelected,
  VoidCallback? onManageScripts,
  VoidCallback? onRevertTemporary,
}) {
  final isMainWindow = context.isMainWindow;
  final sp = context.cSpacings;
  final historyType = HistoryContentType.parse(history.type);
  final availableScripts = scripts
      .where((script) => script.supportsType(historyType))
      .toList();
  final running = runningScript != null;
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
    CMenuEntry.item(
      label: l10n.customScripts,
      icon: const Icon(Icons.auto_fix_high_rounded),
      children: [
        if (runningScript != null)
          CMenuEntry.item(
            label: l10n.scriptRunningIndicator(runningScript.scriptName),
            icon: SizedBox(
              width: sp.iconSm,
              height: sp.iconSm,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: context.appColors.brand,
              ),
            ),
            enabled: false,
          ),
        if (availableScripts.isEmpty && !running)
          CMenuEntry.item(
            label: l10n.scriptNoAvailable,
            enabled: false,
          ),
        for (final script in availableScripts)
          CMenuEntry.item(
            label: script.name,
            icon: const Icon(Icons.play_arrow_rounded),
            enabled: !running && onScriptSelected != null,
            onTap: running || onScriptSelected == null
                ? null
                : () => onScriptSelected(script),
          ),
        if (hasTemporaryOverride) ...[
          const CMenuEntry.separator(),
          CMenuEntry.item(
            label: l10n.scriptRevertTemporary,
            icon: const Icon(Icons.undo_rounded),
            enabled: !running && onRevertTemporary != null,
            onTap: running ? null : onRevertTemporary,
          ),
        ],
        if (onManageScripts != null) ...[
          const CMenuEntry.separator(),
          CMenuEntry.item(
            label: l10n.manageScripts,
            icon: const Icon(Icons.settings_outlined),
            enabled: !running,
            onTap: running ? null : onManageScripts,
          ),
        ],
      ],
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
    // 文字识别只对图片记录有意义，已有结果时文案变为重新识别
    if (history.isImage)
      CMenuEntry.item(
        label: history.hasOcrText ? l10n.ocrRecognizeAgain : l10n.ocrRecognize,
        icon: const Icon(MdiIcons.ocr),
        onTap: () => onSelected(.ocrText),
      ),
    CMenuEntry.item(
      label: l10n.tagsManagement,
      icon: const Icon(Icons.tag),
      onTap: () => onSelected(.tagManager),
    ),
    if (context.isCompactScreen && history.source != null)
      CMenuEntry.item(
        label: l10n.clearSource,
        icon: const Icon(Icons.link_off),
        onTap: () => onSelected(.clearSource),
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
  List<ScriptItem> scripts = const [],
  HistoryScriptRunInfo? runningScript,
  bool hasTemporaryOverride = false,
  ValueChanged<ScriptItem>? onScriptSelected,
  VoidCallback? onManageScripts,
  VoidCallback? onRevertTemporary,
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
    entries: buildHistoryMenuEntries(
      context,
      history,
      onSelected,
      options: options,
      scripts: scripts,
      runningScript: runningScript,
      hasTemporaryOverride: hasTemporaryOverride,
      onScriptSelected: onScriptSelected,
      onManageScripts: onManageScripts,
      onRevertTemporary: onRevertTemporary,
    ),
  );
}
