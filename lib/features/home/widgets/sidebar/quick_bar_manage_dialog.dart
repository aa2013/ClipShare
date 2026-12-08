import 'package:clipshare/core/services/tag/tag_provider.dart';
import 'package:clipshare/core/settings/quick_bar/quick_bar_item_config.dart';
import 'package:clipshare/features/home/utils/quick_bar_visuals.dart';
import 'package:clipshare/features/home/widgets/sidebar/quick_bar_manage_row.dart';
import 'package:clipshare/l10n/l10n.dart';
import 'package:clipshare/shared/enums/history_content_type.dart';
import 'package:clipshare/shared/utils/dialog.dart';
import 'package:clipshare_ui/clipshare_ui.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// 打开「管理快捷栏」弹窗；确认后通过 [onSave] 一次性写回配置。
Future<void> showQuickBarManageDialog(
  BuildContext context, {
  required List<QuickBarItemConfig> items,
  required Future<void> Function(List<QuickBarItemConfig>) onSave,
}) async {
  late final DialogController controller;
  controller = dialogManager.open(
    context,
    QuickBarManageDialog(
      initialItems: items,
      onSave: onSave,
      onClose: () => controller.close(),
    ),
  );
  await controller.future;
}

/// 快捷栏管理弹窗：拖拽排序、改色、移除、添加。
class QuickBarManageDialog extends ConsumerStatefulWidget {
  /// 当前生效的完整条目（含「全部」，内部会过滤）。
  final List<QuickBarItemConfig> initialItems;
  final Future<void> Function(List<QuickBarItemConfig>) onSave;
  final VoidCallback onClose;

  const QuickBarManageDialog({
    super.key,
    required this.initialItems,
    required this.onSave,
    required this.onClose,
  });

  @override
  ConsumerState<QuickBarManageDialog> createState() => _QuickBarManageDialogState();
}

class _QuickBarManageDialogState extends ConsumerState<QuickBarManageDialog> {
  late List<QuickBarItemConfig> _items;

  bool _saving = false;

  @override
  void initState() {
    super.initState();
    // 「全部」固定首位且不可管理，管理列表从其余条目开始。
    _items = [
      for (final item in widget.initialItems)
        if (!item.isAll) item,
    ];
  }

  @override
  Widget build(BuildContext context) {
    final sp = context.cSpacings;
    return CDialogPanel(
      title: l10n.sidebarQuickAccessManage,
      maxWidth: 360,
      maxHeight: 520,
      body: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Flexible(child: _buildList(context)),
          SizedBox(height: sp.sp2),
          CButton(
            label: l10n.sidebarQuickAccessAdd,
            leading: const Icon(Icons.add),
            tone: CButtonTone.plain,
            block: true,
            onPressed: _openAddDialog,
          ),
        ],
      ),
      actions: [
        CButton(
          label: l10n.dialogCancelText,
          tone: CButtonTone.plain,
          onPressed: widget.onClose,
        ),
        CButton(
          label: l10n.confirm,
          onPressed: _saving ? null : _confirm,
        ),
      ],
    );
  }

  Widget _buildList(BuildContext context) {
    if (_items.isEmpty) {
      return Padding(
        padding: EdgeInsets.all(context.cSpacings.sp4),
        child: Text(
          l10n.sidebarQuickAccessManageEmpty,
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 13,
            color: context.appColors.faint,
          ),
        ),
      );
    }
    return ReorderableListView.builder(
      // 列表在弹窗给定高度内按内容收缩；条目超出上限时才在面板内滚动。
      // Keep the list at its natural height and only scroll once items exceed the panel limit.
      shrinkWrap: true,
      padding: EdgeInsets.zero,
      itemCount: _items.length,
      buildDefaultDragHandles: false,
      onReorderItem: _reorder,
      itemBuilder: (context, index) {
        final item = _items[index];
        return QuickBarManageRow(
          key: ValueKey(item.key),
          item: item,
          index: index,
          onChanged: (next) => setState(() => _items[index] = next),
          onRemove: () => setState(() => _items.removeAt(index)),
        );
      },
    );
  }

  void _reorder(int oldIndex, int newIndex) {
    setState(() {
      final item = _items.removeAt(oldIndex);
      _items.insert(newIndex, item);
    });
  }

  Future<void> _confirm() async {
    if (_saving) {
      return;
    }
    setState(() => _saving = true);
    try {
      await widget.onSave(_items);
    } finally {
      if (mounted) {
        setState(() => _saving = false);
      }
    }
    if (!mounted) {
      return;
    }
    widget.onClose();
  }

  /// 添加子弹窗：内容类型与标签分组多选，确认后追加到草稿末尾。
  Future<void> _openAddDialog() async {
    late final DialogController controller;
    controller = dialogManager.open(
      context,
      CPickerDialog(
        open: true,
        title: l10n.sidebarQuickAccessAddTitle,
        groups: _buildAddGroups(),
        searchHint: l10n.search,
        emptyText: l10n.sidebarQuickAccessNoMatch,
        cancelText: l10n.dialogCancelText,
        confirmText: l10n.sidebarQuickAccessAdd,
        onCommit: (keys) {
          final added = <QuickBarItemConfig>[];
          for (final key in keys) {
            final item = _itemFromPickerKey(key);
            if (item != null) {
              added.add(item);
            }
          }
          setState(() => _items = [..._items, ...added]);
          controller.close();
        },
        onClose: () => controller.close(),
      ),
      barrierColor: Colors.transparent,
    );
  }

  /// 候选分组：未加入的内容类型 + 现有标签（按名称排序）。
  List<CPickerGroup> _buildAddGroups() {
    final existing = {for (final item in _items) item.key};
    final typeOptions = [
      for (final type in HistoryContentType.filterable)
        if (type != .all && !existing.contains(quickBarTypePickerKey(type)))
          CPickerOption(key: quickBarTypePickerKey(type), label: type.label),
    ];
    final tags = ref.read(tagProvider).value?.list.toList() ?? <String>[];
    tags.sort();
    final tagOptions = [
      for (final tag in tags)
        if (!existing.contains(quickBarTagPickerKey(tag)))
          CPickerOption(key: quickBarTagPickerKey(tag), label: '#$tag'),
    ];
    return [
      if (typeOptions.isNotEmpty)
        CPickerGroup(
          key: 'types',
          title: l10n.sidebarQuickAccessTypeGroup,
          // 分组头带图标，与下方缩进选项行拉开视觉层级。
          icon: const Icon(Icons.category),
          options: typeOptions,
        ),
      if (tagOptions.isNotEmpty)
        CPickerGroup(
          key: 'tags',
          title: l10n.tags,
          icon: const Icon(Icons.tag),
          options: tagOptions,
        ),
    ];
  }

  /// 解析添加子弹窗回传的候选键。
  QuickBarItemConfig? _itemFromPickerKey(String key) {
    const typePrefix = 'type:';
    const tagPrefix = 'tag:';
    if (key.startsWith(typePrefix)) {
      final HistoryContentType type = .parse(key.substring(typePrefix.length));
      if (type == .all || !HistoryContentType.filterable.contains(type)) {
        return null;
      }
      return QuickBarItemConfig.forType(type);
    }
    if (key.startsWith(tagPrefix)) {
      final tag = key.substring(tagPrefix.length);
      if (tag.isEmpty) {
        return null;
      }
      return QuickBarItemConfig.forTag(tag);
    }
    return null;
  }
}