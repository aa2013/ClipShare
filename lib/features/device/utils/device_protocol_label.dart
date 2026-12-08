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
