import 'dart:async';

import 'package:clipshare/core/database/tables/app_info.dart';
import 'package:clipshare/core/services/clipboard/clipboard_source_provider.dart';
import 'package:clipshare/l10n/l10n.dart';
import 'package:clipshare/shared/widgets/loading/loading.dart';
import 'package:clipshare/shared/widgets/memory_image_with_not_found.dart';
import 'package:clipshare_ui/clipshare_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

class AppIcon extends ConsumerStatefulWidget {
  final String appId;
  final double? iconSize;
  final void Function()? onDeleteClicked;

  const AppIcon({
    super.key,
    required this.appId,
    this.onDeleteClicked,
    this.iconSize,
  });

  @override
  ConsumerState<AppIcon> createState() => _AppIconState();
}

class _AppIconState extends ConsumerState<AppIcon> {
  Widget? appIconImage;
  Key? appIconImageKey;
  AppInfo? appInfo;
  String? _iconRequestedAppId;
  bool _iconRequestFailed = false;
  static const iconSize = 20.0;

  ClipboardSourceNotifier get _sourceNotifier => ref.read(clipboardSourceProvider.notifier);

  AppInfo? getAppInfoByAppId(String appId) {
    // 从剪贴板来源缓存读取：先命中来源库，回退本机已安装应用
    return ref
        .watch(clipboardSourceProvider)
        .value
        ?.getAppInfoByAppId(appId);
  }

  /// 本地已安装应用图标为空时按需加载，加载完成后由来源状态刷新展示。
  void _requestIconIfNeeded(AppInfo appInfo) {
    if (appInfo.iconB64.isNotEmpty || _iconRequestedAppId == appInfo.appId) {
      return;
    }
    _iconRequestedAppId = appInfo.appId;
    _iconRequestFailed = false;
    unawaited(_sourceNotifier.ensureAppIcon(appInfo.appId).then((bytes) {
      // 请求在途期间展示 loading；确认加载失败（无字节产出）时回退占位图标
      if (!mounted || bytes != null) {
        return;
      }
      setState(() => _iconRequestFailed = true);
    }));
  }

  @override
  void didUpdateWidget(covariant AppIcon oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.appId != widget.appId) {
      appInfo = null;
      appIconImage = null;
      appIconImageKey = null;
      _iconRequestedAppId = null;
      _iconRequestFailed = false;
    }
  }

  Widget get notFoundIcon {
    return CTooltip(
      message: l10n.appIconLoadError(appInfo?.name ?? widget.appId),
      child: Icon(
        Icons.error_outline,
        color: Colors.orange,
        size: widget.iconSize ?? iconSize,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final source = widget.appId;
    final size = widget.iconSize ?? iconSize;
    final appInfo = getAppInfoByAppId(source);
    if (appInfo == null) {
      return notFoundIcon;
    }
    _requestIconIfNeeded(appInfo);
    // 图标仍在加载且尚未确认失败时展示 loading 占位
    if (appInfo.iconB64.isEmpty && !_iconRequestFailed) {
      return Loading(width: size);
    }
    if (appInfo.iconB64 == this.appInfo?.iconB64 && appIconImage != null) {
      return appIconImage!;
    }
    this.appInfo = appInfo;
    appIconImageKey = Key(appInfo.iconB64);
    final image = MemImageWithNotFound(
      key: appIconImageKey,
      bytes: appInfo.iconBytes,
      notFoundIcon: notFoundIcon,
      width: size,
      height: size,
    );
    if (widget.onDeleteClicked != null) {
      return CChip(
        label: l10n.source,
        leading: image,
        onDeleted: widget.onDeleteClicked,
      );
    } else {
      appIconImage = CTooltip(
        message: appInfo.name,
        child: image,
      );
    }
    return appIconImage!;
  }
}
