import 'package:clipshare/core/constants/network_constants.dart' as net;

class DiscoverySettings {
  ///设备发现端口
  final int port;

  ///允许被发现
  final bool allowDiscovery;

  ///仅中转模式（调试用）
  final bool onlyForwardMode;

  ///仅手动子网扫描
  final bool onlyManualDiscoverySubNet;

  ///设备发现排除网卡
  final List<String> noDiscoveryIfs;

  const DiscoverySettings({
    this.port = net.port,
    this.allowDiscovery = true,
    this.onlyForwardMode = false,
    this.onlyManualDiscoverySubNet = true,
    this.noDiscoveryIfs = const [],
  });
}
