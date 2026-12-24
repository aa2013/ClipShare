import 'dart:async';

import 'package:clipshare/core/extensions/ref_extension.dart';
import 'package:clipshare/core/services/transport/socket/forward/forward_server_provider.dart';
import 'package:clipshare/core/services/transport/storage/storage_provider.dart';
import 'package:clipshare/core/settings/forward/forward_settings.dart';
import 'package:clipshare/core/settings/forward/forward_settings_provider.dart';
import 'package:clipshare/core/settings/forward/forward_way.dart';
import 'package:clipshare/l10n/l10n.dart';
import 'package:clipshare/shared/extensions/string_extension.dart';
import 'package:clipshare/shared/utils/toast.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// 判断远端存储的基础目录是否为根路径，根路径允许保存但不能用于中转。
bool isRootStorageBaseDir(String baseDir) {
  final normalizedBaseDir = baseDir.trim().unixPath.replaceAll(RegExp(r'/+'), unixDirSeparate);
  return normalizedBaseDir == unixDirSeparate;
}

/// 判断指定中转方式当前绑定的远端存储配置是否使用根路径。
bool usesRootStorageBaseDir(ForwardSettings settings, ForwardWay way) {
  if (way == .webdav) {
    final config = settings.webdavConfig;
    return config != null && isRootStorageBaseDir(config.baseDir);
  }
  if (way == .s3) {
    final config = settings.s3Config;
    return config != null && isRootStorageBaseDir(config.baseDir);
  }
  return false;
}

/// 提示用户根路径配置只能保存，不能作为中转工作目录。
void showRootPathForwardWarn(BuildContext context) {
  toast.warn(context, l10n.rootPathCannotEnableForward);
}

/// 切换中转启用状态并启动/停止对应服务，返回开关是否应保持新状态。
///
/// 启用前校验当前方式所需的配置与根路径；校验失败时提示并返回 false。
Future<bool> setForwardEnabled(
  BuildContext context,
  WidgetRef ref,
  ForwardSettings settings,
  bool enabled,
) async {
  final way = settings.way;
  // 服务依赖在 await 之前取好，避免异步间隙后重新读取。
  final configDao = ref.configDao;
  final storageService = ref.read(storageProvider.notifier);
  final forwardServer = ref.read(forwardServerProvider.notifier);
  if (enabled) {
    if (way == .server && settings.serverConfig == null) {
      toast.error(context, l10n.forwardSettingsForwardEnableRequiredText);
      return false;
    }
    if (way == .webdav && settings.webdavConfig == null) {
      toast.error(context, l10n.forwardSettingsForwardEnableRequiredWebDAVText);
      return false;
    }
    if (way == .s3 && settings.s3Config == null) {
      toast.error(context, l10n.forwardSettingsForwardEnableRequiredS3Text);
      return false;
    }
    if (usesRootStorageBaseDir(settings, way)) {
      showRootPathForwardWarn(context);
      return false;
    }
  }
  await configDao.addOrUpdate(.enableForward, enabled.toString());
  // 刷新值，否则其他非 UI 消费方可能拿到旧值。
  final _ = await ref.refresh(forwardSettingsProvider.future);
  if (enabled) {
    if (way == .server) {
      unawaited(forwardServer.connectForwardServer(true));
    } else {
      unawaited(storageService.start());
    }
  } else {
    if (way == .server) {
      await forwardServer.disConnectForwardServer();
    } else {
      await storageService.stop();
    }
  }
  return true;
}

/// 保存通知服务地址并刷新配置，随后重连存储通知 WebSocket；不影响 server 中转控制连接。
Future<void> saveNotificationServerAddress(WidgetRef ref, String address) async {
  final configDao = ref.configDao;
  final storageService = ref.read(storageProvider.notifier);
  await configDao.addOrUpdate(.notificationServer, address);
  final _ = await ref.refresh(forwardSettingsProvider.future);
  await storageService.reconnectWs();
}
