import 'package:clipshare/core/database/tables/device.dart';
import 'package:clipshare/core/settings/forward/forward_server_config.dart';
import 'package:clipshare/l10n/l10n.dart';
import 'package:clipshare/shared/enums/transport_protocol.dart';

/// 设备在线时卡片协议列与详情抽屉共用的协议名称。
String deviceProtocolLabel(TransportProtocol protocol) {
  switch (protocol) {
    case .server:
      return l10n.forward;
    case .webdav:
      return TransportProtocol.webdav.name.toUpperCase();
    case .s3:
      return TransportProtocol.s3.name.toUpperCase();
    case .direct:
      return l10n.directConnect;
  }
}

/// 离线设备按保存的地址推断协议：匹配存储协议名视为 WebDAV/S3，匹配当前中转服务器地址视为 server，其余按直连处理。
TransportProtocol resolveOfflineDeviceProtocol(Device device, ForwardServerConfig? forwardServer) {
  final address = device.address;
  if (address == TransportProtocol.webdav.name) {
    return .webdav;
  }
  if (address == TransportProtocol.s3.name) {
    return .s3;
  }
  if (forwardServer != null && address == forwardServer.server) {
    return .server;
  }
  return .direct;
}

/// 解析设备当前传输协议：在线时使用注册表协议，离线时回退到保存地址推断。
TransportProtocol resolveDeviceProtocol({
  required TransportProtocol? connectedProtocol,
  required Device device,
  required ForwardServerConfig? forwardServer,
}) {
  return connectedProtocol ?? resolveOfflineDeviceProtocol(device, forwardServer);
}
