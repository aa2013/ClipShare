
import 'dart:async';
import 'dart:ui' as ui;

import 'package:clipshare/l10n/l10n.dart';
import 'package:clipshare/shared/extensions/context_extension.dart';
import 'package:clipshare/shared/extensions/number_extension.dart';
import 'package:clipshare/shared/models/dialog_actions.dart';
import 'package:clipshare/shared/utils/log.dart';
import 'package:clipshare/shared/widgets/base/dialog_actions_bar.dart';
import 'package:clipshare/shared/widgets/layouts/dialog_frame_layout.dart';
import 'package:clipshare/shared/widgets/loading/downloading_dialog.dart';
import 'package:clipshare/shared/widgets/loading/loading.dart';
import 'package:clipshare_ui/clipshare_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nativeapi_flutter/nativeapi_flutter.dart' show WindowId;
import 'package:synchronized/synchronized.dart';

import 'crypto.dart';

class DialogManager {
  DialogManager._();

  static const tag = 'DialogManager';
  static final _displayingDialogs = <String>{};
  static final _dialogDisplayLock = Lock(); // 创建互斥锁

  /// 提示弹窗正文最大高度占屏幕比例，超出后正文滚动。
  static const double _tipsMaxHeightRatio = 0.7;

  /// 提示弹窗最小宽度：短文案不收缩成窄条，保持常规弹窗比例。
  static const double _tipsMinWidth = 320;

  /// 提示弹窗抑制判定：返回 true 时提示弹窗直接取消。
  /// 由应用锁功能注册，验证期间避免弹窗遮挡验证页。
  static bool Function()? suppressTips;

  /// 解析默认遮罩色：弹窗始终启用模糊，固定取模糊态的 10% 黑遮罩。
  static Color _resolveBarrierColor(BuildContext context, Color? override) {
    if (override != null) {
      return override;
    }
    return context.appColors.resolveScrim(true);
  }

  /// 公共的弹窗进出场过渡：毛玻璃模糊 + 淡入淡出，各弹窗统一复用。
  ///
  /// 弹窗始终带背景模糊，不跟随「毛玻璃效果」全局开关。
  /// 传入 [snapshot] 时对冻结的背景快照做静态模糊，不再实时读回整窗背景；
  /// 未传入时回退为实时 `BackdropFilter`。
  static Widget _dialogTransition(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child, {
    CBackdropSnapshotData? snapshot,
    Color? barrierColor,
  }) {
    final material = context.cMaterial;
    final curved = CurvedAnimation(
      parent: animation,
      curve: Curves.easeInOut,
      reverseCurve: Curves.easeInOut,
    );
    final fade = FadeTransition(
      opacity: curved,
      child: child,
    );
    final sigma = material.dialogSigma * curved.value;
    if (snapshot == null) {
      return ClipRRect(
        child: BackdropFilter(
          filter: ui.ImageFilter.blur(
            sigmaX: sigma,
            sigmaY: sigma,
          ),
          child: fade,
        ),
      );
    }
    // 快照遮罩在模糊后的快照上叠回遮罩色，与「背景色再模糊」的外观一致；
    // 快照随进场淡入，按帧直接调制 alpha，避免用不透明度层包住整窗画面。
    // The snapshot scrim puts the barrier tint back over the blurred frame and
    // fades in with the transition; alpha is modulated per frame instead of
    // wrapping the whole window in an opacity layer.
    final tint = barrierColor ?? _resolveBarrierColor(context, null);
    return ClipRRect(
      child: Stack(
        fit: StackFit.expand,
        children: [
          AnimatedBuilder(
            animation: curved,
            builder: (context, _) => _DialogBackdropSnapshot(
              snapshot: snapshot,
              tint: tint,
              opacity: curved.value,
            ),
          ),
          fade,
        ],
      ),
    );
  }

  /// 构建弹窗过渡：优先用打开瞬间烘焙好的背景快照，失败时回退实时模糊。
  /// Builds the dialog transition, preferring a backdrop snapshot blurred at
  /// open time and falling back to the live blur when capture is unavailable.
  static RouteTransitionsBuilder _buildTransition(BuildContext context, Color barrierColor) {
    final snapshot = CBackdropSnapshotBoundary.captureBlurred(
      context,
      sigma: context.cMaterial.dialogSigma,
    );
    if (snapshot == null) {
      return (context, animation, secondaryAnimation, child) => _dialogTransition(
        context,
        animation,
        secondaryAnimation,
        child,
      );
    }
    return (context, animation, secondaryAnimation, child) => _dialogTransition(
      context,
      animation,
      secondaryAnimation,
      child,
      snapshot: snapshot,
      barrierColor: barrierColor,
    );
  }

  /// 打开弹窗路由：若背景中仍有瞬态浮层（菜单、弹层、下拉、提示）或浮层刚移除
  /// 尚未重绘出干净画面，先收起浮层并等待一帧，再捕获背景快照并推入路由，
  /// 避免浮层残影被冻结进遮罩快照。无瞬态浮层时同步推入路由，不增加额外帧。
  static Future<dynamic> _showDialogRoute(
    BuildContext context, {
    required bool dismissible,
    required String? barrierLabel,
    required Color barrierColor,
    required Duration transitionDuration,
    required bool routeTransition,
    required Widget Function(
      BuildContext context,
      Animation<double> animation,
      Animation<double> secondaryAnimation,
    ) pageBuilder,
  }) async {
    if (routeTransition && CTransientOverlay.needsCleanFrame(context)) {
      await CTransientOverlay.dismissAndWait(context);
      if (!context.mounted) {
        return null;
      }
    }
    final RouteTransitionsBuilder transitionBuilder = routeTransition
        ? _buildTransition(context, barrierColor)
        : (context, animation, secondaryAnimation, child) => child;
    return showGeneralDialog(
      barrierDismissible: dismissible,
      barrierLabel: barrierLabel,
      barrierColor: barrierColor,
      context: context,
      transitionDuration: transitionDuration,
      transitionBuilder: transitionBuilder,
      pageBuilder: (context, animation, secondaryAnimation) => pageBuilder(context, animation, secondaryAnimation),
    );
  }

  /// 打开一个自定义 widget 的通用弹窗。
  ///
  /// [dismissible] 控制点击空白处或按返回键是否关闭弹窗；
  /// [barrierColor] 为空时取主题遮罩色。
  DialogController open(
    BuildContext context,
    Widget widget, {
    bool dismissible = true,
    String? barrierLabel,
    Color? barrierColor,
    bool routeTransition = true,
  }) {
    final dlgCtl = DialogController(context);
    final transitionDuration = routeTransition
        ? context.cMotion.overlay
        : Duration.zero;
    final barrier = _resolveBarrierColor(context, barrierColor);
    final future = _showDialogRoute(
      context,
      dismissible: dismissible,
      barrierLabel: dismissible ? barrierLabel ?? '' : null,
      barrierColor: barrier,
      transitionDuration: transitionDuration,
      routeTransition: routeTransition,
      pageBuilder: (context, animation, secondaryAnimation) => _DialogBlurScope(
        child: PopScope(
          canPop: dismissible,
          key: dlgCtl.key,
          child: widget,
        ),
      ),
    );
    dlgCtl.future = future.then((value) => dlgCtl.close());
    return dlgCtl;
  }

  /// 打开通用边框布局弹窗，仅用于非小屏幕。
  ///
  /// 头部由 [icon]/[title]/[showCloseButton] 决定，正文由 [content] 填充；
  /// [width]/[height] 为空时按屏幕尺寸自适应；[fitContent] 为 true 时高度由正文撑开；
  /// [backgroundColor] 为空时使用主题不透明渐变面板；[footer] 为底部通用内容；
  /// [actions] 为底部按钮组（neutral 左、cancel/confirm 右），与 [footer] 可共存；
  /// [scrollable] 控制正文是否由边框包裹滚动；[dismissible] 控制点击空白处或按返回键是否自动关闭；
  /// [barrierColor] 为空时取主题遮罩色；
  /// [onClose] 覆盖取消/确认/右上角关闭时的关闭动作，用于调用方自行回传结果。
  DialogController frame(
    BuildContext context, {
    IconData? icon,
    required String title,
    required Widget content,
    double? width,
    double? height,
    bool fitContent = false,
    bool showCloseButton = true,
    Color? backgroundColor,
    Widget? footer,
    DialogActions? actions,
    bool scrollable = true,
    bool dismissible = true,
    bool autoDismiss = true,
    String? barrierLabel,
    Color? barrierColor,
    VoidCallback? onClose,
  }) {
    final dlgCtl = DialogController(context);
    final transitionDuration = context.cMotion.overlay;
    final barrier = _resolveBarrierColor(context, barrierColor);
    final future = _showDialogRoute(
      context,
      dismissible: dismissible,
      barrierLabel: dismissible ? barrierLabel ?? '' : null,
      barrierColor: barrier,
      transitionDuration: transitionDuration,
      routeTransition: true,
      pageBuilder: (context, animation, secondaryAnimation) => _DialogBlurScope(
        child: PopScope(
          canPop: dismissible,
          key: dlgCtl.key,
          child: DialogFrameLayout(
            icon: icon,
            title: title,
            content: content,
            width: width,
            height: height,
            fitContent: fitContent,
            showCloseButton: showCloseButton,
            backgroundColor: backgroundColor,
            footer: footer,
            actions: actions,
            scrollable: scrollable,
            autoDismiss: autoDismiss,
            onClose: () {
              onClose?.call();
              dlgCtl.close();
            },
          ),
        ),
      ),
    );
    dlgCtl.future = future.then((value) => dlgCtl.close());
    return dlgCtl;
  }

  /// 弹出底部面板。
  ///
  /// [builder] 按面板开合状态构建内容，须把 [open] 与 [onClose] 交给 [CSheet]：
  /// 遮罩与滑入动画由面板自身绘制，遮罩点击与返回键先播完下滑退场再弹栈。
  /// [dismissible] 为 false 时忽略遮罩点击与返回键，只能通过返回的控制器关闭。
  DialogController sheet(
    BuildContext context, {
    required Widget Function(
      BuildContext context,
      bool open,
      VoidCallback? onClose,
    ) builder,
    bool dismissible = true,
  }) {
    late final DialogController dialog;
    dialog = open(
      context,
      _SheetRoutePage(
        dismissible: dismissible,
        onClose: () => dialog.close(),
        builder: builder,
      ),
      // 遮罩由面板绘制并接管点击，路由遮罩保持透明；返回键交给路由页以便先播退场动画
      dismissible: false,
      barrierColor: Colors.transparent,
      routeTransition: false,
    );
    return dialog;
  }

  /// 构建提示弹窗底部按钮。
  List<Widget> _buildTipsActions(
    DialogController dlgCtl,
    bool autoDismiss,
    DialogActions actions,
  ) {
    if (actions.isEmpty) {
      return const [];
    }
    return [
      DialogActionsBar(
        actions: actions,
        autoDismiss: autoDismiss,
        onClose: () => dlgCtl.close(),
      ),
    ];
  }

  /// 弹出提示/确认弹窗；相同 title+text 的内容会去重，只弹出一个。
  Future<DialogController?> tips(
    BuildContext context, {
    required String text,
    bool selectable = false,
    Widget? customWidget,
    String? title,
    bool autoDismiss = true,
    double maxWidth = 480,
    DialogActions actions = const DialogActions(),
  }) async {
    var cancelDisplay = false;
    late String md5;
    await _dialogDisplayLock.synchronized(() {
      md5 = CryptoUtil.toMD5('$title$text');
      if (_displayingDialogs.contains(md5)) {
        cancelDisplay = true;
      } else {
        _displayingDialogs.add(md5);
      }
    });
    if (cancelDisplay || !context.mounted) {
      return null;
    }
    // 验证期间不弹提示，避免提示弹窗遮挡验证页
    if (suppressTips?.call() == true) {
      logger.warn(tag, 'cancel show tips dialog because of authenticating');
      return null;
    }
    title = title ?? l10n.tips;
    final dlgCtl = DialogController(context);
    final transitionDuration = context.cMotion.overlay;
    final barrier = _resolveBarrierColor(context, null);

    final feature = _showDialogRoute(
      context,
      dismissible: autoDismiss,
      barrierLabel: l10n.tips,
      barrierColor: barrier,
      transitionDuration: transitionDuration,
      routeTransition: true,
      pageBuilder: (context, animation, secondaryAnimation) {
        final sp = context.cSpacings;
        final textStyle = TextStyle(
          fontSize: 14,
          color: context.appColors.ink2,
        );
        return _DialogBlurScope(
          child: PopScope(
            canPop: autoDismiss,
            key: dlgCtl.key,
            child: Semantics(
              scopesRoute: true,
              namesRoute: true,
              explicitChildNodes: true,
              label: title,
              child: CDialogPanel(
                title: title,
                maxWidth: maxWidth,
                minWidth: _tipsMinWidth,
                shrinkWrap: true,
                maxHeight: context.screenHeight * _tipsMaxHeightRatio,
                insetPadding: EdgeInsets.symmetric(
                  horizontal: sp.sp5,
                  vertical: sp.sp6,
                ),
                padding: EdgeInsets.all(sp.sp6),
                titleGap: sp.sp2,
                bodyGap: sp.sp3,
                actionsGap: sp.sp5,
                body: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Flexible(
                      child: SingleChildScrollView(
                        child: selectable
                            ? CSelectableText(text, style: textStyle)
                            : Text(text, style: textStyle),
                      ),
                    ),
                    ?customWidget,
                  ],
                ),
                actions: _buildTipsActions(dlgCtl, autoDismiss, actions),
              ),
            ),
          ),
        );
      },
    );
    dlgCtl.future = feature.then((value) => dlgCtl.close()).whenComplete(() => _displayingDialogs.remove(md5));
    return dlgCtl;
  }

  /// 弹出加载中弹窗。
  DialogController loading(
    BuildContext context, {
    bool dismissible = false,
    bool showCancel = false,
    void Function()? onCancel,
    String? loadingText,
    LoadingProgressController? controller,
  }) {
    final dlgCtl = DialogController(context);
    final transitionDuration = context.cMotion.overlay;
    final barrier = _resolveBarrierColor(context, null);
    final feature = _showDialogRoute(
      context,
      dismissible: dismissible,
      barrierLabel: l10n.loading,
      barrierColor: barrier,
      transitionDuration: transitionDuration,
      routeTransition: true,
      pageBuilder: (context, animation, secondaryAnimation) {
        final sp = context.cSpacings;
        return _DialogBlurScope(
          child: PopScope(
            canPop: dismissible,
            key: dlgCtl.key,
            child: Semantics(
              scopesRoute: true,
              namesRoute: true,
              explicitChildNodes: true,
              label: l10n.loading,
              child: CDialogPanel(
                maxWidth: 360,
                insetPadding: EdgeInsets.symmetric(
                  horizontal: sp.sp5,
                  vertical: sp.sp6,
                ),
                padding: EdgeInsets.all(sp.sp6),
                body: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    SizedBox(
                      height: 80,
                      child: Loading(
                        width: 32,
                        description: loadingText != null ? Text(loadingText) : null,
                        controller: controller,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Visibility(
                      visible: showCancel,
                      child: CButton(
                        label: l10n.dialogCancelText,
                        tone: CButtonTone.plain,
                        hoverColor: context.appColors.stateHover,
                        onPressed: () {
                          dlgCtl.close();
                          onCancel?.call();
                        },
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
    dlgCtl.future = feature.then((value) => dlgCtl.close());
    return dlgCtl;
  }

  /// 弹出下载弹窗。
  DialogController downloading(
    BuildContext context, {
    required String url,
    required String filePath,
    required Widget content,
    required void Function(bool) onFinished,
    void Function(dynamic error, dynamic stack)? onError,
    void Function()? onCancel,
  }) {
    final dlgCtl = DialogController(context);
    final transitionDuration = context.cMotion.overlay;
    final barrier = _resolveBarrierColor(context, null);
    final feature = _showDialogRoute(
      context,
      dismissible: false,
      barrierLabel: l10n.downloading,
      barrierColor: barrier,
      transitionDuration: transitionDuration,
      routeTransition: true,
      pageBuilder: (context, animation, secondaryAnimation) {
        return _DialogBlurScope(
          child: PopScope(
            canPop: false,
            key: dlgCtl.key,
            child: DownloadDialog(
              url: url,
              savePath: filePath,
              content: content,
              onCancel: onCancel,
              onFinished: onFinished,
              onError: onError,
            ),
          ),
        );
      },
    );
    dlgCtl.future = feature.then((value) => dlgCtl.close());
    return dlgCtl;
  }

  /// 按 id 关闭指定弹窗；不存在时返回 false。
  Future<bool> closeById(int id, [dynamic value]) {
    return DialogController.closeById(id, value);
  }

  /// 关闭当前所有存活弹窗。
  Future<void> closeAll() {
    return DialogController.closeAll();
  }

  /// 关闭指定窗口的全部弹窗；[animated] 为 false 时直接摘除路由、不播退场动画。
  ///
  /// 按 [DialogController.windowId] 过滤，不会误关其它窗口的弹窗。
  Future<void> closeAllInWindow(
    WindowId? windowId, {
    bool animated = true,
  }) async {
    final dialogs = DialogController._dialogKeyMap.values
        .where((dialog) => dialog.windowId == windowId)
        .toList(growable: false);
    for (final dialog in dialogs) {
      await dialog._close(null, animated: animated);
    }
  }
}

/// 弹窗背景快照层：持有冻结的背景图，路由销毁时释放。
/// Dialog backdrop snapshot layer that owns the frozen image until the route
/// is disposed.
class _DialogBackdropSnapshot extends StatefulWidget {
  const _DialogBackdropSnapshot({
    required this.snapshot,
    required this.tint,
    required this.opacity,
  });

  /// 已烘焙模糊的背景快照，由本组件释放。
  /// Pre-blurred backdrop snapshot, disposed by this widget.
  final CBackdropSnapshotData snapshot;

  /// 叠加在模糊画面之上的遮罩色。
  /// Barrier tint drawn over the blurred frame.
  final Color tint;

  /// 当前进场不透明度，取值 0~1。
  /// Current enter opacity in 0~1.
  final double opacity;

  @override
  State<_DialogBackdropSnapshot> createState() => _DialogBackdropSnapshotState();
}

class _DialogBackdropSnapshotState extends State<_DialogBackdropSnapshot> {
  @override
  void dispose() {
    widget.snapshot.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final opacity = widget.opacity.clamp(0.0, 1.0);
    final snapshot = widget.snapshot;
    // 快照与遮罩色层仅负责绘制；不拦截指针，点击才能落到下层 ModalBarrier 触发遮罩关闭。
    return IgnorePointer(
      child: Stack(
        fit: StackFit.expand,
        children: [
          CBackdropSnapshot(
            image: snapshot.image,
            pixelRatio: snapshot.pixelRatio,
            opacity: opacity,
          ),
          ColoredBox(color: widget.tint.withValues(alpha: widget.tint.a * opacity)),
        ],
      ),
    );
  }
}

/// 弹窗材质作用域：弹窗始终启用毛玻璃，不跟随「毛玻璃效果」全局开关。
///
/// 弹窗内嵌的浮层（选择弹窗、底部面板、日期选择器等）从主题的 [CMaterialConfig]
/// 读取模糊参数，在此局部覆盖 [CMaterialConfig.useBlur] 即可保持模糊；
/// 渐变开关仍沿用全局设置。
class _DialogBlurScope extends StatelessWidget {
  const _DialogBlurScope({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final theme = context.currentTheme;
    final material = context.cMaterial;
    if (material.useBlur) {
      return child;
    }
    // 主题中的其它扩展原样保留，只覆盖模糊开关。
    final extensions = [
      for (final extension in theme.extensions.values)
        if (extension is! CMaterialConfig) extension,
      material.copyWith(useBlur: true),
    ];
    return Theme(
      data: theme.copyWith(extensions: extensions),
      child: child,
    );
  }
}

/// 底部面板的路由页：遮罩点击与返回键走同一条关闭流程，先收起面板播放退场动画，
/// 动画结束后再关闭路由。
class _SheetRoutePage extends StatefulWidget {
  const _SheetRoutePage({
    required this.dismissible,
    required this.onClose,
    required this.builder,
  });

  final bool dismissible;
  final VoidCallback onClose;
  final Widget Function(
    BuildContext context,
    bool open,
    VoidCallback? onClose,
  ) builder;

  @override
  State<_SheetRoutePage> createState() => _SheetRoutePageState();
}

class _SheetRoutePageState extends State<_SheetRoutePage> {
  var _open = true;

  /// 收起面板，待退场动画播完再关闭路由；退场期间的重复请求直接忽略。
  void _requestClose() {
    if (!_open) {
      return;
    }
    final duration = context.cMotion.overlay;
    setState(() => _open = false);
    unawaited(
      Future.delayed(duration, () {
        // 退场期间路由已被其它途径关闭时无需再关
        if (mounted) {
          widget.onClose();
        }
      }),
    );
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop && widget.dismissible) {
          _requestClose();
        }
      },
      child: widget.builder(
        context,
        _open,
        widget.dismissible ? _requestClose : null,
      ),
    );
  }
}

class DialogController {
  static int _lastDialogId = 0;
  final int id = _lastDialogId++;
  final BuildContext context;

  /// 弹窗所属窗口 id；主窗口为 null。用于按窗口批量关闭弹窗。
  final WindowId? windowId;
  late final Future future;
  final GlobalKey key = GlobalKey();
  static const tag = 'DialogController';

  /// 全局存活注册表：记录所有尚未关闭的弹窗，key 为自增 id。
  static final Map<int, DialogController> _dialogKeyMap = {};

  bool get closed => !_dialogKeyMap.containsKey(id);

  DialogController(this.context) : windowId = context.popupWindowId {
    _dialogKeyMap[id] = this;
  }

  /// 关闭本弹窗。
  ///
  /// 栈顶弹窗默认走 pop（保留退场动画并回传 [value]）；被上层遮挡的中间弹窗
  /// Navigator 不允许 pop，只能 removeRoute 直接摘除（无退场动画）。
  /// [animated] 为 false 时栈顶弹窗同样直接摘除，不播退场动画。
  /// 调用本身幂等：已被关闭或正在关闭时直接返回 true。
  Future<bool> close([dynamic value]) => _close(value, animated: true);

  /// 关闭本弹窗且不播退场动画；供窗口隐藏等不产生帧的场景复用。
  Future<bool> _close(dynamic value, {required bool animated}) async {
    if (_dialogKeyMap.remove(id) == null) {
      return true;
    }
    try {
      if (key.currentContext == null) {
        // 弹窗刚 push，widget 尚未挂载时等待一帧后再取。
        logger.debug(tag, 'dialog($id) currentContext = null, wait 100ms');
        await Future.delayed(100.ms);
      }
      final dialogContext = key.currentContext;
      if (dialogContext == null || !dialogContext.mounted) {
        logger.debug(tag, 'dialog.key.currentContext is null or unmounted');
        return false;
      }
      return _removeRoute(dialogContext, value, animated: animated);
    } catch (err, stack) {
      // 关闭失败时恢复注册，允许后续重试。
      _dialogKeyMap[id] = this;
      logger.error(tag, '$err,$stack');
      return false;
    }
  }

  /// 真正执行弹窗 route 的移除，须在 widget 挂载后（同步调用）进行。
  bool _removeRoute(
    BuildContext dialogContext,
    dynamic value, {
    required bool animated,
  }) {
    final route = ModalRoute.of(dialogContext);
    if (route == null) {
      return false;
    }
    final navigator = Navigator.of(dialogContext);
    if (animated && route.isCurrent) {
      navigator.pop(value);
    } else {
      navigator.removeRoute(route);
    }
    return true;
  }

  /// 按 id 关闭指定弹窗。
  static Future<bool> closeById(int id, [dynamic value]) async {
    final dialog = _dialogKeyMap[id];
    if (dialog == null) {
      return false;
    }
    return dialog.close(value);
  }

  /// 关闭当前所有存活弹窗（快照遍历，避免关闭过程中修改表结构）。
  static Future<void> closeAll() async {
    final dialogs = List<DialogController>.of(_dialogKeyMap.values);
    for (final dialog in dialogs) {
      await dialog.close();
    }
  }
}

/// 全局唯一弹窗管理实例。
final dialogManager = DialogManager._();
