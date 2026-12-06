import 'package:clipshare/shared/enums/transport_protocol.dart';
import 'package:clipshare/shared/extensions/platform_extension.dart';

/// 状态条设备清单中的一条在线设备。
class WideStatusDevice {
  /// 设备展示名。
  final String name;

  /// 设备平台，决定清单行图标。
  final PlatformType platform;

  /// 当前连接使用的传输协议，决定清单行副标题。
  final TransportProtocol protocol;

  const WideStatusDevice({
    required this.name,
    required this.platform,
    required this.protocol,
  });
}
