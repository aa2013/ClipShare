import 'package:clipshare/shared/extensions/context_extension.dart';
import 'package:clipshare/shared/widgets/app_bar_back_button.dart';
import 'package:clipshare/shared/widgets/base/sub_page_scope.dart';
import 'package:clipshare_ui/clipshare_ui.dart';
import 'package:material_ui/material_ui.dart';

/// 弹窗内二级页统一头部：返回按钮 + 标题 + 右侧操作区。
class SubPageHeader extends StatelessWidget {
  final String title;
  final List<Widget> actions;

  /// 返回回调；为空时调用所在二级页作用域的 pop。
  final VoidCallback? onBack;

  /// 头部高度固定，避免各二级页内容起始位置跳动。
  static const double _minHeight = 44;

  const SubPageHeader({
    super.key,
    required this.title,
    this.actions = const [],
    this.onBack,
  });

  @override
  Widget build(BuildContext context) {
    final sp = context.cSpacings;
    final scope = SubPageScope.maybeOf(context);
    final handleBack = onBack ?? scope?.controller.pop;
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: _minHeight),
      child: Padding(
        padding: EdgeInsets.fromLTRB(sp.sp2, sp.sp2, sp.sp3, sp.sp1),
        child: Row(
          children: [
            AppBarBackButton(onPressed: handleBack),
            SizedBox(width: sp.sp1),
            Expanded(
              child: Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: context.textTheme.titleMedium,
              ),
            ),
            ...actions,
          ],
        ),
      ),
    );
  }
}
