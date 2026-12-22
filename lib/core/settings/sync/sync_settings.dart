import 'package:clipshare/core/constants/network_constants.dart' as net;

class SyncSettings {
  ///自动同步缺失数据
  final bool autoSyncMissingData;

  ///Android 屏幕解锁后自动复制
  final bool reCopyOnScreenUnlocked;

  ///Android 保存图片到相册
  final bool saveToPictures;

  ///图片同步后自动复制
  final bool autoCopyImageAfterSync;

  ///Android 截图后自动同步图片
  final bool autoCopyImageAfterScreenShot;

  ///同步数据范围
  final int syncOutdateLimitTime;

  ///心跳间隔
  final int heartbeatInterval;

  ///是否屏幕关闭后自动断开所有链接
  final bool autoCloseConnAfterScreenOff;

  ///屏幕亮起时发现设备
  final bool enableAutoSyncOnScreenOpened;

  ///切网时保持连接
  final bool keepConnectionsOnNetworkSwitch;

  const SyncSettings({
    this.autoSyncMissingData = true,
    this.reCopyOnScreenUnlocked = false,
    this.saveToPictures = false,
    this.autoCopyImageAfterSync = false,
    this.autoCopyImageAfterScreenShot = true,
    this.syncOutdateLimitTime = 0,
    this.heartbeatInterval = net.heartbeatInterval,
    this.autoCloseConnAfterScreenOff = false,
    this.enableAutoSyncOnScreenOpened = true,
    this.keepConnectionsOnNetworkSwitch = true,
  });
}
