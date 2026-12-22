import 'package:clipshare/features/settings/enums/settings_search_key.dart';
import 'package:clipshare/features/settings/utils/settings_text_styles.dart';
import 'package:clipshare/features/settings/widgets/card/setting_search_highlight_scope.dart';
import 'package:clipshare/shared/constants/ui_constants.dart';
import 'package:clipshare/shared/extensions/context_extension.dart';
import 'package:clipshare_ui/clipshare_ui.dart';
import 'package:material_ui/material_ui.dart';

import 'setting_entry.dart';

class SettingCard<T> extends StatefulWidget implements SettingEntry {
  final T value;
  final Widget title;

  /// 行首图标；为 null 时行内容整体左对齐。
  final Widget? icon;

  final Widget? description;
  final Widget Function(T val)? action;
  final bool showValueInSub;
  final bool Function(T)? show;
  final void Function()? onTap;
  final void Function(TapDownDetails details)? onTapDown;
  final void Function()? onDoubleTap;
  final EdgeInsetsGeometry? padding;

  /// 行内容的最小高度；为 null 时使用设置行默认的单行标题 + 描述高度。
  final double? contentMinHeight;

  /// 整行是否响应点击；为 false 时不显示 hover 底色与水波纹，
  /// 适用于只有 action 控件可交互的设置行。
  final bool tappable;
  @override
  final List<SettingsSearchKey> searchKeys;
  @override
  final List<String> searchAliases;
  final String? explicitSearchId;

  const SettingCard({
    super.key,
    required this.title,
    required this.value,
    this.icon,
    this.description,
    this.action,
    this.showValueInSub = false,
    this.show,
    this.onTap,
    this.onTapDown,
    this.onDoubleTap,
    this.padding,
    this.contentMinHeight,
    this.tappable = true,
    this.searchKeys = const [],
    this.searchAliases = const [],
    String? searchId,
  }) : explicitSearchId = searchId;

  @override
  bool get visible => show?.call(value) != false;

  @override
  String get searchId {
    if (explicitSearchId != null && explicitSearchId!.isNotEmpty) {
      return explicitSearchId!;
    }
    final parts = [
      ...searchKeys.map((key) => key.name),
      ...searchAliases,
    ];
    return parts.join('|');
  }

  @override
  Widget buildEntry() => this;

  @override
  State<StatefulWidget> createState() {
    return _SettingCardState<T>();
  }
}

class _SettingCardState<T> extends State<SettingCard<T>> with SingleTickerProviderStateMixin {
  bool _readyDoubleClick = false;
  bool _doubleClickWait = false;
  String? _lastHighlightedSearchId;
  late final AnimationController _highlightController;
  late final Animation<double> _highlightOpacity;

  @override
  void initState() {
    super.initState();
    _highlightController = AnimationController(
      vsync: this,
      duration: locateHighlightDuration,
    );
    _highlightOpacity = TweenSequence<double>([
      TweenSequenceItem(tween: Tween(begin: 0, end: 1), weight: 18),
      TweenSequenceItem(tween: Tween(begin: 1, end: 0), weight: 22),
      TweenSequenceItem(tween: Tween(begin: 0, end: 1), weight: 18),
      TweenSequenceItem(tween: Tween(begin: 1, end: 0), weight: 42),
    ]).animate(CurvedAnimation(parent: _highlightController, curve: Curves.easeInOut));
  }

  @override
  void dispose() {
    _highlightController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    //不显示内容
    if (!widget.visible) {
      return const SizedBox.shrink();
    }
    Widget? sub = widget.description;
    if (widget.showValueInSub) {
      sub = Text(widget.value.toString());
    }
    final highlightedSearchId = SettingSearchHighlightScope.maybeOf(context)?.searchId;
    final shouldHighlight = highlightedSearchId != null && highlightedSearchId.isNotEmpty && widget.searchId == highlightedSearchId;
    _startHighlightIfNeeded(shouldHighlight, highlightedSearchId);

    final row = CListRow(
      icon: widget.icon,
      padding: widget.padding,
      hoverable: widget.tappable,
      ripple: widget.tappable,
      onTap: widget.tappable ? _handleTap : null,
      onTapDown: widget.tappable && widget.onTapDown != null ? _handleTapDown : null,
      action: widget.action?.call(widget.value),
      child: ConstrainedBox(
        constraints: BoxConstraints(minHeight: widget.contentMinHeight ?? SettingsTextStyles.settingRowContentHeight),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            DefaultTextStyle(
              style: context.textTheme.bodyMedium!.copyWith(
                    color: context.appColors.ink,
                  ),
              child: widget.title,
            ),
            if (sub != null) ...[
              const SizedBox(height: SettingsTextStyles.titleDescriptionGap),
              DefaultTextStyle(
                style: SettingsTextStyles.settingDescription(context),
                child: sub,
              ),
            ],
          ],
        ),
      ),
    );
    return AnimatedBuilder(
      animation: _highlightOpacity,
      builder: (context, child) {
        final highlightColor = context.colorScheme.primary.withValues(
          alpha: (context.isDarkMode ? 0.22 : 0.14) * _highlightOpacity.value,
        );
        return DecoratedBox(
          decoration: BoxDecoration(
            color: highlightColor,
            borderRadius: context.cRadii.borderMd,
          ),
          child: child,
        );
      },
      child: row,
    );
  }

  void _handleTap() {
    if (widget.onDoubleTap == null) {
      //未设置双击，直接执行单击
      widget.onTap?.call();
      return;
    }
    //设置了双击，且已经点击过一次，执行双击逻辑
    if (_readyDoubleClick) {
      widget.onDoubleTap!.call();
      //双击结束，恢复状态
      _readyDoubleClick = false;
      return;
    }
    _readyDoubleClick = true;
    _doubleClickWait = true;
    //设置了双击，但仅点击了一次，延迟一段时间
    Future.delayed(const Duration(milliseconds: 300), () {
      if (_readyDoubleClick) {
        //指定时间后仍然没有进行第二次点击，进行单击逻辑
        widget.onTap?.call();
      }
      //指定时间后无论是否双击，恢复状态
      _readyDoubleClick = false;
      _doubleClickWait = false;
    });
  }

  void _handleTapDown(TapDownDetails details) {
    if (_doubleClickWait) {
      return;
    }
    if (widget.onDoubleTap == null) {
      //未设置双击，直接执行
      widget.onTapDown?.call(details);
      return;
    }
    Future.delayed(const Duration(milliseconds: 305), () {
      if (_doubleClickWait || _readyDoubleClick) return;
      //指定时间后仍然没有进行第二次点击，进行单击逻辑
      widget.onTapDown?.call(details);
    });
  }

  void _startHighlightIfNeeded(bool shouldHighlight, String? highlightedSearchId) {
    if (!shouldHighlight || highlightedSearchId == _lastHighlightedSearchId) {
      return;
    }
    _lastHighlightedSearchId = highlightedSearchId;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) {
        return;
      }
      Scrollable.ensureVisible(
        context,
        duration: const Duration(milliseconds: 320),
        curve: Curves.easeOutCubic,
        alignment: 0.24,
      );
      _highlightController.forward(from: 0);
    });
  }
}
