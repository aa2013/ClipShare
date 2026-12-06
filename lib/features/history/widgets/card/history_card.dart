import 'dart:io';

import 'package:clipshare/core/constants/platform_constants.dart';
import 'package:clipshare/core/database/app_database.dart';
import 'package:clipshare/core/database/extensions/history_extension.dart';
import 'package:clipshare/core/extensions/history_data_extension.dart';
import 'package:clipshare/features/history/enums/history_card_menu_action.dart';
import 'package:clipshare/features/history/pages/preview_page.dart';
import 'package:clipshare/l10n/l10n.dart';
import 'package:clipshare/routing/app_routes.dart';
import 'package:clipshare/shared/extensions/context_extension.dart';
import 'package:clipshare/shared/extensions/number_extension.dart';
import 'package:clipshare/shared/utils/double_tap_wrapper.dart';
import 'package:clipshare_ui/clipshare_ui.dart';
import 'package:flutter/material.dart';
import 'package:flutter_slidable/flutter_slidable.dart';
import 'package:go_router/go_router.dart';

import 'history_card_content.dart';
import 'history_card_footer.dart';
import 'history_card_header.dart';
import 'history_native_drag_item_wrapper.dart';

class HistoryCard extends StatefulWidget {
  final History history;
  final bool selected;
  final bool selectMode;
  final bool imageMode;
  final VoidCallback? onTap;
  final VoidCallback? onDoubleTap;
  final VoidCallback? onLongPress;
  final VoidCallback? onToggleSelected;

  /// 平板端滑动露出的“更多操作”入口。
  final VoidCallback? onMoreActionsTap;
  final ValueChanged<HistoryCardMenuAction> onMenuSelected;

  const HistoryCard({
    super.key,
    required this.history,
    required this.onMenuSelected,
    this.selected = false,
    this.selectMode = false,
    this.imageMode = false,
    this.onTap,
    this.onDoubleTap,
    this.onLongPress,
    this.onToggleSelected,
    this.onMoreActionsTap,
  });

  @override
  State<StatefulWidget> createState() => _HistoryCardState();
}

class _HistoryCardState extends State<HistoryCard> with TickerProviderStateMixin {
  /// 选中卡片品牌淡底透明度，与原型 `brand-soft 55%` 对齐。
  static const selectedBackgroundAlpha = 0.55;

  var slided = false;
  late final DoubleTapWrapper leftTapWrapper;
  late final DoubleTapWrapper rightTapWrapper;
  late final slidController = SlidableController(this);
  var showOriginData = false;

  @override
  void initState() {
    leftTapWrapper = DoubleTapWrapper(
      doubleTapInterval: 200.ms,
      onTap: (details) {
        if (slided) {
          slidController.close();
          return;
        }
        widget.onTap?.call();
      },
      onDoubleTap: isDesktop ? null : (details) => widget.onDoubleTap?.call(),
    );
    rightTapWrapper = DoubleTapWrapper(
      doubleTapInterval: 200.ms,
      onTap: (details) {
        showMenu(details!.globalPosition);
      },
      onDoubleTap: (details) {
        widget.history.copyContent(context: context, showFeedback: true);
      },
    );
    slidController.animation.addListener(() {
      slided = slidController.animation.value != 0;
    });
    super.initState();
  }

  @override
  void dispose() {
    slidController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final card = _buildCard();
    final Widget child;
    final wrapSlidable = shouldWrapSlidable(
      mobilePlatform: isMobile,
      selectMode: widget.selectMode,
    );
    if (wrapSlidable) {
      child = _buildSlidable(card);
    } else {
      child = HistoryNativeDragItemWrapper(history: widget.history, child: card);
    }
    return GestureDetector(
      // 多选态禁用单卡右键菜单，交互统一为点选
      onSecondaryTapDown: widget.selectMode
          ? null
          : (details) {
              rightTapWrapper.call(details);
            },
      child: ClipRRect(child: child),
    );
  }

  Widget _buildCard() {
    final colors = context.appColors;
    final material = context.cMaterial;
    // 未选中回落玻璃卡默认底色，选中铺品牌淡底；在两者之间插值做微过渡
    final targetColor = widget.selected
        ? colors.brandSoft.withValues(alpha: selectedBackgroundAlpha)
        : colors.resolveCardGlassBg(material.resolveBlur(null));
    final content = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        HistoryCardHeader(
          history: widget.history,
          showOriginData: showOriginData,
          selectMode: widget.selectMode,
          selected: widget.selected,
          onOriginButtonClicked: () {
            setState(() {
              showOriginData = !showOriginData;
            });
          },
        ),
        buildContent(context),
        HistoryCardFooter(history: widget.history),
      ],
    );
    return TweenAnimationBuilder<Color?>(
      tween: ColorTween(end: targetColor),
      duration: context.cMotion.micro,
      curve: context.cMotion.ease,
      builder: (context, color, child) {
        //todo glass 应该是可空参数，若空则根据主题来决定
        return CCard(
          tone: .glass,
          color: color,
          onTap: leftTapWrapper.wrapperTap,
          onLongPress: () {
            widget.onLongPress?.call();
          },
          child: child!,
        );
      },
      child: content,
    );
  }

  /// 移动端常驻的滑动容器：向终点方向滑动触发多选，平板端向起点方向滑动露出更多操作。
  Widget _buildSlidable(Widget child) {
    final showMoreActions = shouldShowMoreActionsPane(
      mobilePlatform: isMobile,
      compactScreen: context.isCompactScreen,
      selectMode: widget.selectMode,
    );
    return Slidable(
      key: ValueKey(widget.history.id),
      controller: slidController,
      startActionPane: ActionPane(
        motion: const SizedBox.shrink(),
        extentRatio: 0.01,
        dismissible: DismissiblePane(
          onDismissed: () {},
          dismissThreshold: 0.1,
          confirmDismiss: () {
            slidController.close();
            widget.onToggleSelected?.call();
            return Future.value(false);
          },
        ),
        children: const [],
      ),
      endActionPane: showMoreActions ? _buildMoreActionsPane() : null,
      child: child,
    );
  }

  /// 平板端滑动露出的“更多操作”面板。
  ActionPane _buildMoreActionsPane() {
    return ActionPane(
      extentRatio: 0.3,
      motion: const ScrollMotion(),
      children: [
        SlidableAction(
          onPressed: (_) => widget.onMoreActionsTap?.call(),
          autoClose: true,
          backgroundColor: Colors.blueGrey,
          foregroundColor: Colors.white,
          icon: Icons.menu,
          borderRadius: context.cRadii.borderMd,
          label: l10n.moreActions,
        ),
      ],
    );
  }

  Widget buildContent(BuildContext context) {
    if (widget.imageMode) {
      return IntrinsicHeight(
        child: GestureDetector(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: Image.file(
              File(widget.history.content),
              fit: BoxFit.fitWidth,
              width: 200,
            ),
          ),
          onTap: () {
            context.pushNamed(
              AppRoutes.imagePreview.name,
              extra: PreviewRouteArgs(history: widget.history),
            );
          },
        ),
      );
    }
    return Expanded(
      child: Container(
        alignment: Alignment.centerLeft,
        child: HistoryCardContent(
          history: widget.history,
          showOriginData: showOriginData,
        ),
      ),
    );
  }

  ///右键菜单
  void showMenu(Offset position) {
    CContextMenuPanel.show(
      context,
      globalPosition: position,
      entries: [
        CMenuEntry.item(
          label: widget.history.top ? l10n.cancelTopUp : l10n.topUp,
          icon: Icon(widget.history.top ? Icons.push_pin : Icons.push_pin_outlined),
          onTap: () => widget.onMenuSelected(HistoryCardMenuAction.top),
        ),
        if (widget.history.isText)
          CMenuEntry.item(
            label: l10n.segmentWords,
            icon: const Icon(Icons.grain),
            onTap: () => widget.onMenuSelected(HistoryCardMenuAction.segment),
          ),
        if (widget.history.canCopy)
          CMenuEntry.item(
            label: l10n.copyContent,
            icon: const Icon(Icons.copy),
            onTap: () => widget.onMenuSelected(HistoryCardMenuAction.copy),
          ),
        if (!widget.history.isFile)
          CMenuEntry.item(
            label: widget.history.sync ? l10n.resyncRecord : l10n.syncRecord,
            icon: const Icon(Icons.sync),
            onTap: () => widget.onMenuSelected(HistoryCardMenuAction.resync),
          ),
        if (widget.history.isFile || widget.history.isImage)
          CMenuEntry.item(
            label: l10n.openFile,
            icon: const Icon(Icons.file_open),
            onTap: () => widget.onMenuSelected(HistoryCardMenuAction.openFile),
          ),
        if (widget.history.isFile || widget.history.isImage)
          CMenuEntry.item(
            label: l10n.openFileFolder,
            icon: const Icon(Icons.folder),
            onTap: () => widget.onMenuSelected(HistoryCardMenuAction.openFileFolder),
          ),
        CMenuEntry.item(
          label: l10n.tagsManagement,
          icon: const Icon(Icons.tag),
          onTap: () => widget.onMenuSelected(HistoryCardMenuAction.tagManager),
        ),
        if (!widget.history.isFile && !widget.history.isImage)
          CMenuEntry.item(
            label: l10n.modifyContent,
            icon: const Icon(Icons.edit_note),
            onTap: () => widget.onMenuSelected(HistoryCardMenuAction.modify),
          ),
        CMenuEntry.item(
          label: l10n.delete,
          icon: const Icon(Icons.delete_outline),
          danger: true,
          onTap: () => widget.onMenuSelected(HistoryCardMenuAction.delete),
        ),
      ],
    );
  }
}

/// 卡片是否需要用滑动容器包裹。
///
/// 移动端常驻包裹，使滑动在任何状态都能触发多选；桌面端仅多选态包裹用于滑动补选，
/// 非多选态保留原生拖拽。
bool shouldWrapSlidable({
  required bool mobilePlatform,
  required bool selectMode,
}) {
  return mobilePlatform || selectMode;
}

/// 是否展示滑动露出的“更多操作”面板。
///
/// 仅平板（移动端且非紧凑屏幕）的非多选态展示：手机小屏滑动专用于触发多选，
/// 桌面端多选态滑动用于补选，均不展示更多操作。
bool shouldShowMoreActionsPane({
  required bool mobilePlatform,
  required bool compactScreen,
  required bool selectMode,
}) {
  return mobilePlatform && !compactScreen && !selectMode;
}
