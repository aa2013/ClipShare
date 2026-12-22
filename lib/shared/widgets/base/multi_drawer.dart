import 'dart:async';
import 'dart:ui' as ui;
import 'package:clipshare_ui/clipshare_ui.dart';
import 'package:flutter/scheduler.dart';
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
  /// 栈内存在同一实例重复入栈时移除最上层的那项。
  /// 返回是否实际移除。
  bool remove(Widget widget) {
    final index = _stack.lastIndexOf(widget);
    if (index < 0) {
      return false;
    }
    _stack.removeAt(index);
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

/// 单个抽屉的滑入/滑出动画条目，与控制器栈中的抽屉实例一一对应。
class _DrawerEntry {
  _DrawerEntry({
    required this.drawer,
    required this.slideController,
    required this.slideAnimation,
  });

  final Widget drawer;
  final AnimationController slideController;
  final Animation<double> slideAnimation;

  void dispose() {
    slideController.dispose();
  }
}

class _MultiDrawerState extends State<MultiDrawer> with TickerProviderStateMixin {
  MultiDrawerController get controller => widget.controller;
  static const defaultPadding = EdgeInsets.all(8);
  static const defaultDuration = Duration(milliseconds: 200);
  late final AnimationController _overlayController;
  late final Animation<double> _overlayAnimation;

  /// 与控制器栈按序对齐的抽屉动画条目。
  final List<_DrawerEntry> _entries = [];

  /// 已出栈但尚未到帧末释放的动画条目。
  final List<_DrawerEntry> _pendingDispose = [];

  var _popFuture = Future.value();

  /// 遮罩使用的冻结背景快照；打开根抽屉时捕获，全部关闭后释放。
  /// Frozen backdrop snapshot for the scrim, captured when the root drawer
  /// opens and disposed once all drawers are closed.
  CBackdropSnapshotData? _backdropSnapshot;

  /// 是否正在等待瞬态浮层收起并绘制出干净背景帧，期间不展示新抽屉。
  /// Whether waiting for transient overlays to clear and a clean backdrop frame
  /// to paint; new drawers stay hidden during the wait.
  var _waitingCleanFrame = false;

  Duration get _drawerDuration => widget.duration ?? defaultDuration;

  @override
  void initState() {
    controller.addListener(onDrawerChanged);
    controller._state = this;
    _overlayController = AnimationController(
      duration: _drawerDuration,
      vsync: this,
    );
    _overlayAnimation = Tween<double>(begin: 0, end: 1).animate(
      CurvedAnimation(
        parent: _overlayController,
        curve: Curves.easeInOut,
      ),
    );
    // 宿主重建（如横竖屏切换）时按已有栈恢复抽屉与遮罩，不重播入场动画
    _reconcileEntries(animateNew: false);
    if (_entries.isNotEmpty) {
      _overlayController.value = 1;
    }

    super.initState();
  }

  @override
  void dispose() {
    _disposeBackdropSnapshot();
    controller.removeListener(onDrawerChanged);
    if (identical(controller._state, this)) {
      controller._state = null;
    }
    _overlayController.dispose();
    for (final entry in _entries) {
      entry.dispose();
    }
    _entries.clear();
    for (final entry in _pendingDispose) {
      entry.dispose();
    }
    _pendingDispose.clear();
    super.dispose();
  }

  /// 捕获当前画面并烘焙模糊作为遮罩背景快照；非空闲绘制阶段或捕获失败时返回 null。
  /// Captures and bakes the current frame for the scrim, or returns null outside
  /// an idle phase or when capture fails.
  CBackdropSnapshotData? _captureBackdropSnapshot() {
    final phase = SchedulerBinding.instance.schedulerPhase;
    if (phase != SchedulerPhase.idle && phase != SchedulerPhase.postFrameCallbacks) {
      return null;
    }
    return CBackdropSnapshotBoundary.captureBlurred(
      context,
      sigma: context.cMaterial.scrimSigma,
    );
  }

  /// 释放并清空背景快照。
  /// Disposes and clears the backdrop snapshot.
  void _disposeBackdropSnapshot() {
    _backdropSnapshot?.dispose();
    _backdropSnapshot = null;
  }

  /// 为指定抽屉创建滑入/滑出动画条目。
  _DrawerEntry _createEntry(Widget drawer, {required bool animate}) {
    final slideController = AnimationController(
      duration: _drawerDuration,
      vsync: this,
    );
    final slideAnimation = Tween<double>(begin: -widget.width, end: 0).animate(
      CurvedAnimation(parent: slideController, curve: Curves.easeInOut),
    );
    if (animate) {
      slideController.forward();
    } else {
      slideController.value = 1;
    }
    return _DrawerEntry(
      drawer: drawer,
      slideController: slideController,
      slideAnimation: slideAnimation,
    );
  }

  /// 按控制器栈同步动画条目：保留仍在栈内抽屉的条目，清理已出栈条目，为栈内
  /// 抽屉补建缺失条目。以抽屉实例身份匹配，确保移除顺序任意时条目不串位。
  void _reconcileEntries({bool animateNew = true}) {
    final drawers = controller.children;
    final pool = List<_DrawerEntry>.of(_entries);
    final next = <_DrawerEntry>[];
    for (final drawer in drawers) {
      var index = pool.indexWhere((entry) => identical(entry.drawer, drawer));
      if (index >= 0) {
        next.add(pool.removeAt(index));
        continue;
      }
      next.add(_createEntry(drawer, animate: animateNew));
    }
    final stale = List<_DrawerEntry>.of(pool);
    pool.clear();
    _entries
      ..clear()
      ..addAll(next);
    _disposeEntriesLater(stale);
  }

  /// 延后到帧末释放出栈条目的动画控制器，避免构建树仍引用已释放的动画。
  void _disposeEntriesLater(List<_DrawerEntry> entries) {
    if (entries.isEmpty) {
      return;
    }
    _pendingDispose.addAll(entries);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      for (final entry in entries) {
        if (_pendingDispose.remove(entry)) {
          entry.dispose();
        }
      }
    });
  }

  void onDrawerChanged({bool cleanFrameReady = false}) {
    if (!mounted) {
      return;
    }
    final value = controller.value;
    if (_waitingCleanFrame) {
      // 等待干净帧期间的栈变化不能丢弃，完成后统一按栈同步
      return;
    }
    if (!cleanFrameReady &&
        value.isPush &&
        value.widget != null &&
        CTransientOverlay.needsCleanFrame(context)) {
      _waitingCleanFrame = true;
      unawaited(
        CTransientOverlay.dismissAndWait(context).then((_) {
          if (!mounted) {
            return;
          }
          _waitingCleanFrame = false;
          onDrawerChanged(cleanFrameReady: true);
        }),
      );
      return;
    }
    _reconcileEntries();
    if (controller.isEmpty) {
      // 抽屉已全部移除，兜底清除可能残留的遮罩；再排空帧，让遮罩模糊占用的整页离屏纹理到期释放
      _overlayController.reset();
      _disposeBackdropSnapshot();
      drainFrames();
    } else if (value.isPush && (controller.isRoot || _overlayController.isDismissed)) {
      // 遮罩跟随栈：根抽屉出现，或遮罩已被关闭动画复位时，重新显示遮罩
      _overlayController.forward();
      // 遮罩显示前冻结背景，后续用静态模糊替代实时读回。
      _disposeBackdropSnapshot();
      _backdropSnapshot = _captureBackdropSnapshot();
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
        duration: _drawerDuration,
        curve: Curves.easeInOut,
        width: widget.width,
        padding: widget.padding ?? defaultPadding,
        child: child,
      ),
    );
  }

  Future<void> pop() async {
    _popFuture = _popFuture.then((_) async {
      if (controller.isEmpty) {
        return;
      }
      if (_entries.isEmpty) {
        // 栈与动画条目脱节时直接出栈，避免点击遮罩无响应
        controller.pop();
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
      final entry = _entries.last;
      final drawer = controller.current;
      // 遮罩收回不播放动画：点击空白处时立即移除，避免遮罩淡出延迟
      if (controller.length <= 1) {
        _overlayController.reset();
      }
      await entry.slideController.reverse();
      return Future.delayed(_drawerDuration, () {
        // 按引用移除，避免误删关闭期间新 push 的抽屉
        controller.remove(drawer);
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    if (controller.isEmpty) {
      return const SizedBox.shrink();
    }
    final drawers = controller.children;
    if (_waitingCleanFrame && _entries.isEmpty) {
      return const SizedBox.shrink();
    }
    final visibleCount = drawers.length < _entries.length ? drawers.length : _entries.length;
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
              final snapshot = _backdropSnapshot;
              if (snapshot == null) {
                scrim = BackdropFilter(
                  filter: ui.ImageFilter.blur(
                    sigmaX: progress * scrimSigma,
                    sigmaY: progress * scrimSigma,
                  ),
                  child: scrim,
                );
              } else {
                // 有背景快照时绘制烘焙好的模糊图，不再实时读回整窗背景；
                // 透明度由绘制参数调制，避免用不透明度层包住整窗画面。
                scrim = Stack(
                  fit: StackFit.expand,
                  children: [
                    CBackdropSnapshot(
                      image: snapshot.image,
                      pixelRatio: snapshot.pixelRatio,
                      opacity: progress,
                    ),
                    scrim,
                  ],
                );
              }
              return ClipRect(
                child: IgnorePointer(
                  // 遮罩已复位（弹出最后一个抽屉后）时不再拦截指针，让点击穿透到下层
                  ignoring: _overlayController.isDismissed,
                  child: scrim,
                ),
              );
            },
          ),
          for (var i = 0; i < visibleCount; i++)
            AnimatedBuilder(
              // 按抽屉实例绑定 key，栈内下标位移时避免复用前一个抽屉的状态
              key: ObjectKey(drawers[i]),
              animation: _entries[i].slideController,
              builder: (context, child) {
                final animation = _entries[i].slideAnimation;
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
