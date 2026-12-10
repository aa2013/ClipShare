import 'package:clipshare/core/database/app_database_provider.dart';
import 'package:clipshare/features/history/providers/history_export_provider.dart';
import 'package:clipshare/features/history/providers/history_search_ui_provider.dart';
import 'package:clipshare/features/history/providers/search_provider.dart';
import 'package:clipshare/features/history/widgets/filter/filter_detail.dart';
import 'package:clipshare/l10n/l10n.dart';
import 'package:clipshare/shared/extensions/context_extension.dart';
import 'package:clipshare_ui/clipshare_ui.dart';
import 'package:flutter_material_design_icons/flutter_material_design_icons.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// 操作行图标边长。
const double _actionIconSize = 16;

/// 小屏历史搜索页内容：重置/导出操作行 + 五维条件表单。
///
/// 关键词由顶栏搜索行维护，这里只编辑五维条件；两者在提交时一并生效。
class HistorySearchView extends ConsumerWidget {
  const HistorySearchView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sp = context.cSpacings;
    final search = ref.watch(searchProvider);
    final draft = ref.watch(
      historySearchUiProvider.select((state) => state.filter),
    );
    final ui = ref.read(historySearchUiProvider.notifier);
    return SingleChildScrollView(
      // 底部导航悬浮在内容之上，滚动区留出可滚到导航上方的空间。
      padding: EdgeInsets.fromLTRB(
        sp.sp4,
        sp.sp2,
        sp.sp4,
        sp.sp4 + context.compactNavContentInset,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _buildActions(context, ref),
          SizedBox(height: sp.sp4),
          FilterDetail(
            value: draft,
            devices: search.devices,
            tags: search.tags,
            sources: search.sources,
            onChanged: ui.setFilter,
          ),
        ],
      ),
    );
  }

  /// 操作行：重置在左、导出在右。
  Widget _buildActions(BuildContext context, WidgetRef ref) {
    final ui = ref.read(historySearchUiProvider.notifier);
    return Row(
      children: [
        CButton(
          label: l10n.reset,
          size: .sm,
          tone: .plain,
          onPressed: ui.reset,
        ),
        const Spacer(),
        CButton(
          label: l10n.output,
          size: .sm,
          tone: .plain,
          leading: const Icon(MdiIcons.trayArrowUp, size: _actionIconSize),
          onPressed: () => _export(context, ref),
        ),
      ],
    );
  }

  /// 导出当前草稿匹配的历史：条件取表单草稿，关键词取搜索行草稿。
  void _export(BuildContext context, WidgetRef ref) {
    final ui = ref.read(historySearchUiProvider);
    final filter = ui.filter.copyWith(content: ui.keyword);
    final exportNotifier = ref.read(historyExportProvider.notifier);
    exportNotifier.export(context, (lastId) {
      final db = ref.read(appDbProvider).requireValue;
      return db.historyDao.getHistoriesPageByFilter(filter, true, lastId);
    });
  }
}
