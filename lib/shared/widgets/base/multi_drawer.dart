import 'dart:async';
import 'dart:ui';
import 'package:clipshare_ui/clipshare_ui.dart';
import 'package:material_ui/material_ui.dart';

//返回 true 则正常关闭，否则阻止关闭
typedef BeforeDrawerClosed = FutureOr<bool> Function();

@immutable
class _MultiDrawerChangedValue {
  final bool isPush;
  final Widget? widget;
  final BeforeDrawerClosed? onClosed;

  const _MultiDrawerChangedValue({
    required this.isPush,
    this.widget,
    this.onClosed,
  });
}

class MultiDrawerController extends ValueNotifier<_MultiDrawerChangedValue> {
  final List<Widget> _stack = [];
  static const popValue = _MultiDrawerChangedValue(isPush: false);
  _MultiDrawerState? _state;

  MultiDrawerController([Widget? root]) : super(_MultiDrawerChangedValue(isPush: true, widget: root)) {
    if (root != null) {
      _stack.add(root);
    }
  }

  List<Widget> get children => List.from(_stack);

  bool get isEmpty => _stack.isEmpty;

  bool get isRoot => _stack.length == 1;

  int get length => _stack.length;

  Widget get current => _stack.last;

  ///[onDrawerClosed] 返回 true 则正常关闭，否则阻止关闭
  void push(Widget widget, BeforeDrawerClosed? onDrawerClosed) {
    _stack.add(widget);
    value = _MultiDrawerChangedValue(isPush: true, widget: widget, onClosed: onDrawerClosed);
  }

  Future<void> popWithAnimation() async {
    await _state?.pop();
  }

  Widget pop() {
    if (isEmpty) {
      throw 'no elements can be pop';
    }
    final drawer = _stack.removeLast();
    value = const _MultiDrawerChangedValue(isPush: false);
    return drawer;
  }

  void closeAll() {
    _stack.clear();
    // 这里不可以用const，否则value视为不变
    value = const _MultiDrawerChangedValue(isPush: false);
  }

  /// 按引用移除指定抽屉。
  ///
  /// 关闭动画结束时间晚于用户再次点击的时刻，期间可能已 push 新抽屉；
  /// 用引用精确移除本次关闭的抽屉，避免误删新 push 的抽屉。
  /// 返回是否实际移除。
  bool remove(Widget widget) {
    if (!_stack.remove(widget)) {
      return false;
    }
    // 这里不可以用const，否则value视为不变
    // ignore: prefer_const_constructors
    value = _MultiDrawerChangedValue(isPush: false);
    return true;
  }
}

class MultiDrawer extends StatefulWidget {
  final MultiDrawerController controller;
  final double width;
  final EdgeInsets? padding;
  final Duration? duration;

  const MultiDrawer({
    super.key,
    required this.controller,
    this.width = 400,
    this.padding,
    this.duration,
  });

  @override
  State<StatefulWidget> createState() => _MultiDrawerState();
}

class _MultiDrawerState extends State<MultiDrawer> with TickerProviderStateMixin {
  MultiDrawerController get controller => widget.controller;
  static const defaultPadding = EdgeInsets.all(8);
  static const defaultDuration = Duration(milliseconds: 200);
  late final AnimationController _overlayController;
  late final Animation<double> _overlayAnimation;
  final List<AnimationController> _slideControllers = [];
  final List<Animation<double>> _slideAnimations = [];
  var _popFuture = Future.value();

  @override
  void initState() {
    controller.addListener(onDrawerChanged);
    controller._state = this;
    _overlayController = AnimationController(
      duration: widget.duration ?? defaultDuration,
      vsync: this,
    );
    _overlayAnimation = Tween<double>(begin: 0, end: 1).animate(
      CurvedAnimation(
        parent: _overlayController,
        curve: Curves.easeInOut,
      ),
    );

    super.initState();
  }

  @override
  void dispose() {
    controller.removeListener(onDrawerChanged);
    super.dispose();
  }

  void onDrawerChanged() {
    final value = controller.value;
    if (value.isPush) {
      if (value.widget != null) {
        final slideController = AnimationController(
          duration: widget.duration ?? defaultDuration,
          vsync: this,
        );
        final slideAnimation = Tween<double>(begin: -1 * widget.width, end: 0).animate(
          CurvedAnimation(parent: slideController, curve: Curves.easeInOut),
        );
        _slideControllers.add(slideController);
        _slideAnimations.add(slideAnimation);
        slideController.forward();
        // 遮罩跟随栈：根抽屉出现，或遮罩已被关闭动画复位时，重新显示遮罩
        if (controller.isRoot || _overlayController.isDismissed) {
          _overlayController.forward();
        }
      }
    } else if (controller.isEmpty) {
      // 抽屉已全部移除，兜底清除可能残留的遮罩
      _overlayController.reset();
    }
    setState(() {});
  }

  Widget buildDrawer(Widget child, [double right = 0]) {
    return Positioned(
      right: right,
      top: 0,
      bottom: 0,
      // 展开/收起时宽度平滑过渡；抽屉本身固定贴右侧，宽度变化表现为向左伸缩
      child: AnimatedContainer(
        duration: widget.duration ?? defaultDuration,
        curve: Curves.easeInOut,
        width: widget.width,
        padding: widget.padding ?? defaultPadding,
        child: child,
      ),
    );
  }

  Future<void> pop() async {
    _popFuture = _popFuture.then((_) async {
      if (_slideControllers.isEmpty) {
        return;
      }
      final value = controller.value;
      final futureOr = value.onClosed?.call() ?? true;
      var allowClose = false;
      if (futureOr is Future<bool>) {
        allowClose = await futureOr.catchError((_) => false);
      } else {
        allowClose = futureOr;
      }
      if (!allowClose) {
        return;
      }
      final drawer = controller.current;
      final slideController = _slideControllers.last;
      final slideAnimation = _slideAnimations.last;
      // 遮罩收回不播放动画：点击空白处时立即移除，避免遮罩淡出延迟
      if (controller.isRoot) {
        _overlayController.reset();
      }
      await slideController.reverse();
      return Future.delayed(widget.duration ?? defaultDuration, () {
        // 按引用移除，避免误删关闭期间新 push 的抽屉
        if (controller.remove(drawer)) {
          _slideControllers.remove(slideController);
          _slideAnimations.remove(slideAnimation);
        }
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    if (controller.isEmpty) {
      return const SizedBox.shrink();
    }
    final drawers = controller.children;
    // 抽屉遮罩固定启用，不受模糊开关影响；颜色与强度直接取主题 token。
    final material = context.cMaterial;
    final colors = context.appColors;
    final scrimColor = colors.scrim;
    final scrimSigma = material.scrimSigma;
    return Positioned.fill(
      child: Stack(
        children: [
          AnimatedBuilder(
            animation: _overlayController,
            builder: (context, child) {
              final animation = _overlayAnimation;
              final progress = animation.value;
              Widget scrim = GestureDetector(
                onTap: pop,
                child: SizedBox.expand(
                  child: ColoredBox(
                    color: scrimColor.withValues(alpha: scrimColor.a * progress),
                  ),
                ),
              );
              scrim = BackdropFilter(
                filter: ImageFilter.blur(
                  sigmaX: progress * scrimSigma,
                  sigmaY: progress * scrimSigma,
                ),
                child: scrim,
              );
              return ClipRect(
                child: IgnorePointer(
                  // 遮罩已复位（弹出最后一个抽屉后）时不再拦截指针，让点击穿透到下层
                  ignoring: _overlayController.isDismissed,
                  child: scrim,
                ),
              );
            },
          ),
          for (var i = 0; i < drawers.length; i++)
            AnimatedBuilder(
              // 按抽屉实例绑定 key，栈内下标位移时避免复用前一个抽屉的状态
              key: ObjectKey(drawers[i]),
              animation: _slideControllers[i],
              builder: (context, child) {
                final animation = _slideAnimations[i];
                final right = animation.value;
                return buildDrawer(child!, right);
              },
              child: drawers[i],
            ),
        ],
      ),
    );
  }
}
