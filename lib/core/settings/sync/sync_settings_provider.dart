import 'package:clipshare/core/constants/network_constants.dart' as net;
import 'package:clipshare/core/extensions/ref_extension.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import 'sync_settings.dart';

part 'sync_settings_provider.g.dart';

@Riverpod(keepAlive: true)
Future<SyncSettings> syncSettings(Ref ref) async {
  final cfg = await ref.configDaoAsync;
  return SyncSettings(
    autoSyncMissingData: await cfg.getConfigByKey(.autoSyncMissingData, true),
    reCopyOnScreenUnlocked: await cfg.getConfigByKey(.recopyOnScreenUnlocked, false),
    saveToPictures: await cfg.getConfigByKey(.saveToPictures, false),
    autoCopyImageAfterSync: await cfg.getConfigByKey(.autoCopyImageAfterSync, false),
    autoCopyImageAfterScreenShot: await cfg.getConfigByKey(.autoCopyImageAfterScreenShot, true),
    syncOutdateLimitTime: await cfg.getConfigByKey(.syncOutdateLimitTime, 0),
    heartbeatInterval: await cfg.getConfigByKey(.heartbeatInterval, net.heartbeatInterval),
    autoCloseConnAfterScreenOff: await cfg.getConfigByKey(.autoCloseConnAfterScreenOff, false),
    enableAutoSyncOnScreenOpened: await cfg.getConfigByKey(.enableAutoSyncOnScreenOpened, true),
    keepConnectionsOnNetworkSwitch: await cfg.getConfigByKey(.keepConnectionsOnNetworkSwitch, true),
  );
}
