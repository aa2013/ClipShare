import 'package:clipshare/features/history/widgets/search/history_search_bar.dart';
import 'package:clipshare/features/history/widgets/search/history_search_view.dart';
import 'package:clipshare/shared/extensions/context_extension.dart';
import 'package:material_ui/material_ui.dart';

/// 小屏历史搜索页（独立路由）：搜索行 + 五维条件表单。
///
/// 草稿状态源随页面创建时从当前生效条件回填，提交才写回搜索状态；
/// 返回直接销毁草稿。独立成页后整屏覆盖首页壳，不再显示悬浮底部导航。
class HistorySearchPage extends StatelessWidget {
  const HistorySearchPage({super.key});

  @override
  Widget build(BuildContext context) {
    // 搜索状态按所在窗口隔离，搜索行与条件表单共用同一窗口 id。
    final windowId = context.popupWindowId;
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: SafeArea(
        child: Column(
          children: [
            HistorySearchBar(windowId: windowId),
            Expanded(child: HistorySearchView(windowId: windowId)),
          ],
        ),
      ),
    );
  }
}
