import 'package:clipshare/features/history/providers/history_search_ui_provider.dart';
import 'package:clipshare/l10n/l10n.dart';
import 'package:clipshare/shared/widgets/app_bar_back_button.dart';
import 'package:clipshare_ui/clipshare_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nativeapi_flutter/nativeapi_flutter.dart' show WindowId;

/// 小屏历史搜索页顶栏：返回 + 搜索框 + 搜索。
///
/// 返回弹出搜索页并丢弃草稿；回车与搜索按钮提交关键词与筛选条件后返回列表。
class HistorySearchBar extends ConsumerStatefulWidget {
  /// 所属窗口的原生窗口 id；null 表示主窗口。
  final WindowId? windowId;

  const HistorySearchBar({super.key, this.windowId});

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
    final draft = ref.read(historySearchUiProvider(widget.windowId));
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
      historySearchUiProvider(widget.windowId).select((state) => state.keyword),
    );
    if (keyword != _syncedKeyword) {
      _syncedKeyword = keyword;
      if (_controller.text != keyword) {
        _controller.text = keyword;
      }
    }
    return Container(
      // 搜索行与顶栏共享平台栏高，保证首尾按钮的触控区域。
      constraints: BoxConstraints(minHeight: CAppBar.toolbarHeight),
      padding: EdgeInsets.symmetric(horizontal: sp.sp4, vertical: sp.sp1),
      child: Row(
        spacing: sp.sp2,
        children: [
          AppBarBackButton(onPressed: _close),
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

  /// 返回：弹出搜索页，草稿随页面销毁丢弃，已生效条件保持不变。
  void _close() {
    Navigator.maybePop(context);
  }

  /// 提交草稿应用搜索并返回历史列表。
  void _submit() {
    final ui = ref.read(historySearchUiProvider(widget.windowId).notifier);
    ui.submit();
    Navigator.maybePop(context);
  }

  /// 关键词草稿随输入实时更新，供搜索页导出使用。
  void _onChanged(String value) {
    final ui = ref.read(historySearchUiProvider(widget.windowId).notifier);
    ui.setKeyword(value);
  }
}
