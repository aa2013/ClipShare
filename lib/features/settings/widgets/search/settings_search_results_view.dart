import 'package:clipshare/features/settings/enums/settings_section.dart';
import 'package:clipshare/features/settings/utils/settings_layout.dart';
import 'package:clipshare/features/settings/utils/settings_search_items.dart';
import 'package:clipshare/l10n/l10n.dart';
import 'package:clipshare/l10n/l10n_provider.dart';
import 'package:clipshare/shared/extensions/context_extension.dart';
import 'package:clipshare_ui/clipshare_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// 宽屏设置搜索结果：右侧结果列表，点击跳转对应分区并闪烁定位。
class SettingsSearchResultsView extends ConsumerWidget {
  final String query;

  /// 点击结果项：切分区、清搜索并携带搜索项 id 定位。
  final ValueChanged<SettingsSearchItem> onItemTap;

  const SettingsSearchResultsView({
    super.key,
    required this.query,
    required this.onItemTap,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(appLocalizationsProvider);
    final sp = context.cSpacings;
    final isCompact = context.isCompactScreen;
    final items = buildAllSettingsSearchItems(context, ref)
                  .where((item) {
                    return item.matches(query) && isSettingsSectionAvailable(item.section, isCompact);
                  })
                  .toList();
    if (items.isEmpty) {
      return SafeArea(child: _buildEmpty(context));
    }
    return SafeArea(
      child: ListView(
        padding: SettingsLayout.contentPadding,
        children: [
          CCard(
            tone: .glass,
            padding: CCardPadding.sm,
            child: Column(
              spacing: sp.sp1,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final item in items)
                  _SettingsSearchResultRow(
                    item: item,
                    onTap: () => onItemTap(item),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// 搜索空态：居中图标 + 提示文字，与原型一致。
  Widget _buildEmpty(BuildContext context) {
    final colors = context.appColors;
    final sp = context.cSpacings;
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.search_off_rounded, size: _emptyIconSize, color: colors.faint),
          SizedBox(height: sp.sp2),
          Text(
            l10n.settingsSearchNoMatch,
            style: TextStyle(fontSize: CTextTheme.fs100, color: colors.faint),
          ),
        ],
      ),
    );
  }
}

/// 空态图标尺寸，与原型一致。
const double _emptyIconSize = 28;

/// 单条搜索结果：图标 + 标题/分区描述 + 所属分区名。
class _SettingsSearchResultRow extends StatelessWidget {
  /// 分区名最大宽度，避免长分区名把整行撑到溢出。
  static const _actionMaxWidth = 120.0;

  /// 标题与描述的行距。
  static const _lineGap = 2.0;

  final SettingsSearchItem item;
  final VoidCallback onTap;

  const _SettingsSearchResultRow({
    required this.item,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final section = item.section;
    final sectionSubtitle = section.subtitle;
    return CListRow(
      icon: Icon(section.icon),
      hoverable: true,
      ripple: true,
      onTap: onTap,
      action: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: _actionMaxWidth),
        child: Text(
          section.title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          textAlign: TextAlign.end,
          style: TextStyle(fontSize: CTextTheme.fs100, color: colors.muted),
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            item.title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(fontSize: CTextTheme.fs200, color: colors.ink),
          ),
          if (sectionSubtitle.isNotEmpty) ...[
            const SizedBox(height: _lineGap),
            Text(
              sectionSubtitle,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: CTextTheme.fs100, color: colors.muted),
            ),
          ],
        ],
      ),
    );
  }
}
