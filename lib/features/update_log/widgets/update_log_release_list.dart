import 'package:clipshare/features/update_log/enums/update_log_entry_kind.dart';
import 'package:clipshare/features/update_log/models/update_log_entry.dart';
import 'package:clipshare/features/update_log/models/update_log_release.dart';
import 'package:clipshare/l10n/l10n.dart';
import 'package:clipshare/shared/extensions/context_extension.dart';
import 'package:clipshare_ui/clipshare_ui.dart';
import 'package:material_ui/material_ui.dart';

/// 按版本分组展示更新日志内容。
///
/// 每个版本一张玻璃卡片，版本头可点击折叠；条目按 ✨/🛠️/⚡ 分类展示并保留可选复制。
class UpdateLogReleaseList extends StatefulWidget {
  const UpdateLogReleaseList({
    super.key,
    required this.releases,
    this.contentPadding,
  });

  final List<UpdateLogRelease> releases;
  final EdgeInsetsGeometry? contentPadding;

  @override
  State<UpdateLogReleaseList> createState() => _UpdateLogReleaseListState();
}

class _UpdateLogReleaseListState extends State<UpdateLogReleaseList> {
  final Set<int> _collapsed = {};

  @override
  Widget build(BuildContext context) {
    final sp = context.cSpacings;
    final releases = widget.releases;
    if (releases.isEmpty) {
      return CEmpty(text: l10n.failedToReadUpdateLog);
    }
    return ListView(
      padding: widget.contentPadding ?? EdgeInsets.symmetric(horizontal: sp.sp3, vertical: sp.sp2),
      children: [
        for (var i = 0; i < releases.length; i++) ...[
          _buildReleaseCard(context, releases[i], index: i),
          if (i < releases.length - 1) SizedBox(height: sp.sp2),
        ],
        SizedBox(height: sp.sp4),
      ],
    );
  }

  /// 构建单个版本卡片：版本折叠面板 + 分类条目。
  Widget _buildReleaseCard(BuildContext context, UpdateLogRelease release, {required int index}) {
    final sp = context.cSpacings;
    final radii = context.cRadii;
    final collapsed = _collapsed.contains(index);
    return CCard(
      tone: .glass,
      customPadding: EdgeInsets.all(sp.sp3),
      borderRadius: radii.borderLg,
      child: CFold(
        open: !collapsed,
        onChanged: (open) {
          setState(() {
            if (open) {
              _collapsed.remove(index);
            } else {
              _collapsed.add(index);
            }
          });
        },
        icon: const Icon(Icons.update),
        title: Text(
          release.version,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        child: Padding(
          padding: EdgeInsets.only(top: sp.sp2),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final entry in release.entries) ...[
                _buildEntry(context, entry),
                if (entry != release.entries.last) SizedBox(height: sp.sp2),
              ],
            ],
          ),
        ),
      ),
    );
  }

  /// 构建单条变更或版本提示：类别图标 + 可选正文。
  Widget _buildEntry(BuildContext context, UpdateLogEntry entry) {
    final sp = context.cSpacings;
    final colors = context.appColors;
    if (entry.kind == .note) {
      return Container(
        padding: EdgeInsets.symmetric(horizontal: sp.sp2, vertical: sp.sp1),
        decoration: BoxDecoration(
          color: colors.warningSoft,
          borderRadius: context.cRadii.borderMd,
        ),
        child: CSelectableText(
          entry.text,
          style: context.textTheme.bodySmall?.copyWith(color: colors.warning, height: CTextTheme.lhSnug),
        ),
      );
    }
    final icon = _kindIcon(entry.kind);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (icon.isNotEmpty) ...[
          ExcludeSemantics(
            child: SizedBox(
              width: sp.iconSm,
              child: Text(icon, style: const TextStyle(fontSize: CTextTheme.fs200, height: CTextTheme.lhSnug)),
            ),
          ),
          SizedBox(width: sp.sp2),
        ],
        Expanded(
          child: CSelectableText(
            entry.text,
            style: context.textTheme.bodyMedium?.copyWith(height: CTextTheme.lhSnug),
          ),
        ),
      ],
    );
  }

  /// 返回类别对应的 emoji 图标；未分类条目不显示图标。
  String _kindIcon(UpdateLogEntryKind kind) {
    switch (kind) {
      case .added:
        return '✨';
      case .fixed:
        return '🛠️';
      case .improved:
        return '⚡';
      case .note:
      case .other:
        return '';
    }
  }
}
