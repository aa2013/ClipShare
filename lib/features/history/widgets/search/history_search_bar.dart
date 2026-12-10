import 'package:clipshare/features/history/providers/history_search_ui_provider.dart';
import 'package:clipshare/l10n/l10n.dart';
import 'package:clipshare_ui/clipshare_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// 搜索行高度，与节栏 [CMobileBar] 同高。
const double _barMinHeight = 44;

/// 小屏历史搜索行：接管节栏，返回 + 搜索框 + 搜索。
///
/// 返回关闭搜索页并丢弃草稿；回车与搜索按钮提交关键词与筛选条件。
class HistorySearchBar extends ConsumerStatefulWidget {
  const HistorySearchBar({super.key});

  @override
  ConsumerState<HistorySearchBar> createState() => _HistorySearchBarState();
}

class _HistorySearchBarState extends ConsumerState<HistorySearchBar> {
  late final TextEditingController _controller;

  /// 已同步到输入框的草稿关键词：只在草稿被外部改写（重置）时回写，
  /// 用户输入过程中不回写，避免光标跳动。
  late String _syncedKeyword;

  @override
  void initState() {
    super.initState();
    final draft = ref.read(historySearchUiProvider);
    _syncedKeyword = draft.keyword;
    _controller = TextEditingController(text: draft.keyword);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final sp = context.cSpacings;
    final keyword = ref.watch(
      historySearchUiProvider.select((state) => state.keyword),
    );
    if (keyword != _syncedKeyword) {
      _syncedKeyword = keyword;
      if (_controller.text != keyword) {
        _controller.text = keyword;
      }
    }
    return Container(
      constraints: const BoxConstraints(minHeight: _barMinHeight),
      padding: EdgeInsets.symmetric(horizontal: sp.sp4, vertical: sp.sp1),
      child: Row(
        spacing: sp.sp2,
        children: [
          CIconButton(
            size: .sm,
            tooltip: l10n.back,
            onPressed: _close,
            icon: const Icon(Icons.chevron_left),
          ),
          Expanded(
            child: CInput(
              controller: _controller,
              autofocus: true,
              placeholder: l10n.historySearchPlaceholder,
              prefixIcon: const Icon(Icons.search),
              clearable: true,
              clearTooltip: l10n.clear,
              onClear: () => _onChanged(''),
              onChanged: _onChanged,
              onSubmitted: (_) => _submit(),
            ),
          ),
          CIconButton(
            size: .sm,
            tooltip: l10n.search,
            onPressed: _submit,
            icon: const Icon(Icons.search_rounded),
          ),
        ],
      ),
    );
  }

  /// 返回：关闭搜索页，已生效条件保持不变。
  void _close() {
    final ui = ref.read(historySearchUiProvider.notifier);
    ui.close();
  }

  /// 提交草稿并回到历史列表。
  void _submit() {
    final ui = ref.read(historySearchUiProvider.notifier);
    ui.submit();
  }

  /// 关键词草稿随输入实时更新，供搜索页导出使用。
  void _onChanged(String value) {
    final ui = ref.read(historySearchUiProvider.notifier);
    ui.setKeyword(value);
  }
}
