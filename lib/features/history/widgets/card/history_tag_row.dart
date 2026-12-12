import 'dart:async';

import 'package:clipshare/core/services/tag/tag_provider.dart';
import 'package:clipshare/features/tags/tag_edit_entry.dart';
import 'package:clipshare/l10n/l10n.dart';
import 'package:clipshare_ui/clipshare_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

class HistoryTagRow extends ConsumerWidget {
  final int hisId;
  final Color? clipBgColor;

  /// 是否按整行换行排列；抽屉内使用，卡片头部保持横向滚动。
  final bool wrap;

  /// 是否在末尾展示添加标签按钮。
  final bool showAddButton;

  /// 行首额外内容，排在标签之前。
  final Widget? leading;

  const HistoryTagRow({
    super.key,
    required this.hisId,
    this.clipBgColor = const Color(0x1a000000),
    this.wrap = false,
    this.showAddButton = false,
    this.leading,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tagState = ref.watch(tagProvider).value;
    final tags = tagState?.getTagList(hisId) ?? const <String>{};
    void openTagEdit() {
      unawaited(showTagEdit(context, ref, hisId));
    }

    final Widget? addButton;
    if (!showAddButton) {
      addButton = null;
    } else if (tags.isEmpty) {
      // 无标签时给带文案的入口，避免只有一个加号难以理解
      addButton = CButton(
        size: .sm,
        leading: const Icon(Icons.add),
        label: l10n.addTag,
        onPressed: openTagEdit,
      );
    } else {
      addButton = CIconButton(
        tooltip: l10n.addTag,
        icon: const Icon(Icons.add),
        size: .sm,
        onPressed: openTagEdit,
      );
    }
    if (wrap) {
      final sp = context.cSpacings;
      return Wrap(
        spacing: sp.sp2,
        runSpacing: sp.sp2,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          if (leading != null) leading!,
          for (final tag in tags)
            CChip(
              label: '#$tag',
              selected: true,
            ),
          if (addButton != null) addButton,
        ],
      );
    }
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          if (leading != null) ...[
            leading!,
            const SizedBox(width: 5),
          ],
          for (final tag in tags)
            Container(
              margin: const EdgeInsets.only(left: 5),
              child: CChip(label: '#$tag', selected: true),
            ),
          if (addButton != null) ...[
            const SizedBox(width: 5),
            addButton,
          ],
        ],
      ),
    );
  }
}
