import 'dart:async';

import 'package:clipshare/core/database/tables/app_info.dart';
import 'package:clipshare/core/services/clipboard/clipboard_source_provider.dart';
import 'package:clipshare/shared/widgets/loading/loading.dart';
import 'package:clipshare/shared/widgets/memory_image_with_not_found.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// 按需加载应用图标的展示组件。
///
/// 只有组件实际挂载且来源缺少图标时才向本机来源服务请求图标，
/// provider 状态更新后自动刷新展示。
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

  ClipboardSourceNotifier get _sourceNotifier => ref.read(clipboardSourceProvider.notifier);

  /// 图标为空且当前应用尚未请求过时，按需加载本机已安装应用图标。
  void _ensureIcon(AppInfo app) {
    if (app.iconB64.isNotEmpty || _requestedAppId == app.appId) {
      return;
    }
    _requestedAppId = app.appId;
    _requestFailed = false;
    unawaited(_sourceNotifier.ensureAppIcon(app.appId).then((bytes) {
      // 请求在途期间展示 loading；确认加载失败（无字节产出）时回退空白占位
      if (!mounted || bytes != null) {
        return;
      }
      setState(() => _requestFailed = true);
    }));
  }

  @override
  void didUpdateWidget(covariant LazyAppIcon oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.app.appId != widget.app.appId) {
      _requestedAppId = null;
      _requestFailed = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final sourceState = ref.watch(clipboardSourceProvider).value;
    final cachedApp = sourceState?.getAppInfoByAppId(widget.app.appId);
    // 来源状态已补齐图标时优先展示缓存，否则使用调用方传入的来源信息
    final app = cachedApp != null && cachedApp.iconB64.isNotEmpty ? cachedApp : widget.app;
    _ensureIcon(app);
    if (app.iconB64.isEmpty) {
      // 图标仍在加载且尚未确认失败时展示 loading 占位
      return _requestFailed
          ? SizedBox(width: widget.size, height: widget.size)
          : Loading(width: widget.size);
    }
    return MemImageWithNotFound(
      bytes: app.iconBytes,
      width: widget.size,
      height: widget.size,
    );
  }
}