import 'package:clipshare/l10n/l10n.dart';
import 'package:clipshare/shared/extensions/number_extension.dart';
import 'package:clipshare/shared/widgets/base/reorderable_proxy.dart';
import 'package:clipshare_ui/clipshare_ui.dart';
import 'package:material_ui/material_ui.dart';

/// 规则页各页签共用的列表骨架：空态提示、横向留白与（可重排）列表。
class RuleListTabBody<T> extends StatelessWidget {
  final List<T> items;
  final ScrollController? controller;
  final Widget Function(BuildContext context, T item, int index) itemBuilder;

  /// 是否可拖拽重排；为 true 时必须提供 [onReorder]。
  final bool reorderable;
  final void Function(int oldIndex, int newIndex)? onReorder;

  const RuleListTabBody({
    super.key,
    required this.items,
    required this.itemBuilder,
    this.controller,
    this.reorderable = false,
    this.onReorder,
  }) : assert(!reorderable || onReorder != null, '可重排列表必须提供 onReorder');

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) {
      return CEmpty(text: l10n.emptyData);
    }
    final padding = 2.insetH;
    if (reorderable) {
      return Padding(
        padding: padding,
        child: ReorderableListView.builder(
          scrollController: controller,
          itemCount: items.length,
          buildDefaultDragHandles: false,
          proxyDecorator: transparentReorderableProxy,
          onReorderItem: onReorder!,
          itemBuilder: (context, index) => itemBuilder(context, items[index], index),
        ),
      );
    }
    return Padding(
      padding: padding,
      child: ListView.builder(
        controller: controller,
        itemCount: items.length,
        itemBuilder: (context, index) => itemBuilder(context, items[index], index),
      ),
    );
  }
}
