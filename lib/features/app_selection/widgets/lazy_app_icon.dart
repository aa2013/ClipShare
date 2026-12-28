import 'dart:async';
import 'dart:typed_data';

import 'package:clipshare/core/database/tables/app_info.dart';
import 'package:clipshare/core/services/clipboard/clipboard_source_provider.dart';
import 'package:clipshare/shared/widgets/loading/loading.dart';
import 'package:clipshare/shared/widgets/memory_image_with_not_found.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// 按需加载应用图标的展示组件。
///
/// 图标只在组件进入可滚动视口的可见范围后才请求：选择弹窗这类列表会把成百上千行
/// 一次性挂载（分组列表按内容求高，无法懒加载），逐行立即请求会把原生侧线程与
/// 位图内存打爆，导致部分请求永不返回、界面一直停在 loading。
/// 请求结果自身也参与展示，不依赖来源状态传播。
class LazyAppIcon extends ConsumerStatefulWidget {
  final AppInfo app;
  final double size;

  const LazyAppIcon({
    super.key,
    required this.app,
    required this.size,
  });

  @override
  ConsumerState<LazyAppIcon> createState() => _LazyAppIconState();
}

class _LazyAppIconState extends ConsumerState<LazyAppIcon> {
  String? _requestedAppId;
  bool _requestFailed = false;

  /// 按需加载直接返回的图标字节：不依赖来源状态回写也能结束 loading。
  Uint8List? _loadedBytes;

  /// 最近一次判定的可见性；null 表示尚未按实际布局判定。
  bool? _visible;

  /// 所属滚动组件：滚动时重新判定可见性。
  ScrollableState? _scrollable;

  /// 帧后判定已排期，避免同一帧重复排期。
  var _checkScheduled = false;

  ClipboardSourceNotifier get _sourceNotifier => ref.read(clipboardSourceProvider.notifier);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final scrollable = Scrollable.maybeOf(context);
    if (scrollable != _scrollable) {
      _scrollable?.position.removeListener(_onScrollChanged);
      _scrollable = scrollable;
      _scrollable?.position.addListener(_onScrollChanged);
    }
  }

  @override
  void dispose() {
    _scrollable?.position.removeListener(_onScrollChanged);
    super.dispose();
  }

  /// 滚动后可见性可能变化，安排一次帧后重新判定。
  void _onScrollChanged() {
    if (_visible != true) {
      _scheduleVisibilityCheck();
    }
  }

  /// 帧后按实际布局判定可见性，变化时触发重建。
  void _scheduleVisibilityCheck() {
    if (_checkScheduled) {
      return;
    }
    _checkScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _checkScheduled = false;
      if (!mounted) {
        return;
      }
      final visible = _computeVisible();
      if (visible != _visible) {
        setState(() => _visible = visible);
      }
    });
  }

  /// 按当前布局判断组件是否落在所属滚动视口的可见区域内；
  /// 不在任何滚动视口内时视为可见。
  bool _computeVisible() {
    final selfBox = context.findRenderObject();
    if (selfBox is! RenderBox || !selfBox.attached || !selfBox.hasSize) {
      return false;
    }
    final scrollableBox = _scrollable?.context.findRenderObject();
    if (scrollableBox is! RenderBox || !scrollableBox.attached || !scrollableBox.hasSize) {
      return true;
    }
    final selfRect = MatrixUtils.transformRect(
      selfBox.getTransformTo(scrollableBox),
      Offset.zero & selfBox.size,
    );
    return selfRect.overlaps(Offset.zero & scrollableBox.size);
  }

  /// 图标为空且当前应用尚未请求过时，按需加载本机已安装应用图标。
  void _ensureIcon(AppInfo app) {
    if (app.iconB64.isNotEmpty || _requestedAppId == app.appId) {
      return;
    }
    _requestedAppId = app.appId;
    _requestFailed = false;
    unawaited(_requestIcon(app.appId));
  }

  /// 请求图标并按结果刷新：拿到字节直接展示，确认失败时回退空白占位。
  Future<void> _requestIcon(String appId) async {
    Uint8List? bytes;
    try {
      bytes = await _sourceNotifier.ensureAppIcon(appId);
    } catch (_) {
      bytes = null;
    }
    if (!mounted) {
      return;
    }
    if (bytes == null || bytes.isEmpty) {
      setState(() => _requestFailed = true);
      return;
    }
    setState(() => _loadedBytes = bytes);
  }

  @override
  void didUpdateWidget(covariant LazyAppIcon oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.app.appId != widget.app.appId) {
      _requestedAppId = null;
      _requestFailed = false;
      _loadedBytes = null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final sourceState = ref.watch(clipboardSourceProvider).value;
    final cachedApp = sourceState?.getAppInfoByAppId(widget.app.appId);
    // 来源状态已补齐图标时优先展示缓存，否则使用调用方传入的来源信息
    final app = cachedApp != null && cachedApp.iconB64.isNotEmpty ? cachedApp : widget.app;
    // 来源信息没带图标时用按需加载的结果，两者都没有才算未就绪
    final bytes = app.iconB64.isNotEmpty ? app.iconBytes : _loadedBytes;
    if (bytes != null) {
      return MemImageWithNotFound(
        bytes: bytes,
        width: widget.size,
        height: widget.size,
      );
    }
    // 不在滚动视口内：只占位不请求，避免列表里成百上千行同时发起图标加载
    if (Scrollable.maybeOf(context) != null) {
      if (_visible != true) {
        _scheduleVisibilityCheck();
        return _buildPlaceholder();
      }
    }
    _ensureIcon(app);
    // 图标仍在加载且尚未确认失败时展示 loading 占位
    return _wrapSized(_requestFailed ? _buildPlaceholder() : Loading(width: widget.size));
  }

  /// 未就绪时的占位：不挂 loading 动画，避免大量不可见行常驻动画控制器。
  Widget _buildPlaceholder() {
    return SizedBox(width: widget.size, height: widget.size);
  }

  /// 把所有展示分支都收进固定尺寸盒子：行内松约束下 loading 的 Center 会撑满整行宽度。
  Widget _wrapSized(Widget child) {
    return SizedBox(width: widget.size, height: widget.size, child: child);
  }
}
