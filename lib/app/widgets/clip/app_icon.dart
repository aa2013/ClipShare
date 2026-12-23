import 'dart:convert';

import 'package:clipshare/app/data/enums/translation_key.dart';
import 'package:clipshare/app/data/repository/entity/tables/app_info.dart';
import 'package:clipshare/app/services/channels/multi_window_channel.dart';
import 'package:clipshare/app/services/clipboard_source_service.dart';
import 'package:clipshare/app/widgets/memory_image_with_not_found.dart';
import 'package:clipshare/app/widgets/rounded_chip.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:get/get_core/src/get_main.dart';

class AppIcon extends StatefulWidget {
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
  State<AppIcon> createState() => _AppIconState();
}

class _AppIconState extends State<AppIcon> {
  final multiWindowService = Get.find<MultiWindowChannelService>();
  Widget? appIconImage;

  Key? appIconImageKey;

  AppInfo? appInfo;
  String? _loadedIconB64;
  String? _iconRequestedAppId;
  static const iconSize = 20.0;
  static var caches = <String, AppInfo>{};

  AppInfo? getAppInfoByAppId(String appId) {
    try {
      final sourceService = Get.find<ClipboardSourceService>();
      return sourceService.getAppInfoByAppId(appId);
    } catch (_) {
      if (caches.containsKey(appId)) {
        return caches[appId];
      }
      multiWindowService.getAllSources(0).then((list) {
        caches.clear();
        for (var item in list) {
          caches[item.appId] = item;
        }
        setState(() {});
      });
      return null;
    }
  }

  /// 本地已安装应用图标为空时按需加载，加载完成后刷新
  void _requestIconIfNeeded(AppInfo appInfo) {
    if (appInfo.iconB64.isNotEmpty || _iconRequestedAppId == appInfo.appId) {
      return;
    }
    try {
      final sourceService = Get.find<ClipboardSourceService>();
      _iconRequestedAppId = appInfo.appId;
      sourceService.ensureAppIcon(appInfo.appId).then((bytes) {
        if (!mounted || bytes == null || bytes.isEmpty) {
          return;
        }
        if (appInfo.iconB64.isEmpty) {
          appInfo.iconB64 = base64Encode(bytes);
        }
        setState(() {});
      });
    } catch (_) {
      // 多窗口等没有来源服务的场景保持原有来源获取逻辑
    }
  }

  @override
  void didUpdateWidget(covariant AppIcon oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.appId != widget.appId) {
      appInfo = null;
      appIconImage = null;
      appIconImageKey = null;
      _loadedIconB64 = null;
      _iconRequestedAppId = null;
    }
  }

  Widget get notFoundIcon {
    return Tooltip(
      message: TranslationKey.appIconLoadError.trParams({
        "appName": appInfo?.name ?? widget.appId,
      }),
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
    final appInfo = getAppInfoByAppId(source);
    if (appInfo == null) {
      return notFoundIcon;
    }
    _requestIconIfNeeded(appInfo);
    if (appInfo.iconB64 == _loadedIconB64 && appIconImage != null) {
      return appIconImage!;
    }
    this.appInfo = appInfo;
    _loadedIconB64 = appInfo.iconB64;
    appIconImageKey = Key(appInfo.iconB64);
    final image = MemImageWithNotFound(
      bytes: appInfo.iconBytes,
      notFoundIcon: notFoundIcon,
      width: iconSize,
      height: iconSize,
    );
    if (widget.onDeleteClicked != null) {
      return RoundedChip(
        label: Text(TranslationKey.source.tr),
        avatar: image,
        deleteIcon: const Icon(Icons.clear),
        onDeleted: widget.onDeleteClicked,
      );
    } else {
      appIconImage = Tooltip(
        message: appInfo.name,
        child: image,
      );
    }
    return appIconImage!;
  }
}
