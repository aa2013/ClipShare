import 'package:clipshare/core/database/tables/device.dart';
import 'package:clipshare/core/settings/forward/forward_server_config.dart';
import 'package:clipshare/features/device/utils/device_protocol_label.dart';
import 'package:clipshare/shared/enums/transport_protocol.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final forwardServer = ForwardServerConfig(host: '10.0.0.1', port: 12345);

  test('离线设备按保存地址识别存储中转与中转服务器协议', () {
    final webdav = emptyDevice(guid: '1', address: TransportProtocol.webdav.name);
    final s3 = emptyDevice(guid: '2', address: TransportProtocol.s3.name);
    final server = emptyDevice(guid: '3', address: forwardServer.server);
    final direct = emptyDevice(guid: '4', address: '192.168.1.10:42317');

    expect(resolveOfflineDeviceProtocol(webdav, forwardServer), TransportProtocol.webdav);
    expect(resolveOfflineDeviceProtocol(s3, forwardServer), TransportProtocol.s3);
    expect(resolveOfflineDeviceProtocol(server, forwardServer), TransportProtocol.server);
    expect(resolveOfflineDeviceProtocol(direct, forwardServer), TransportProtocol.direct);
    expect(resolveOfflineDeviceProtocol(server, null), TransportProtocol.direct);
  });

  test('在线协议优先于离线地址推断', () {
    final device = emptyDevice(guid: '1', address: TransportProtocol.webdav.name);

    expect(
      resolveDeviceProtocol(
        connectedProtocol: .direct,
        device: device,
        forwardServer: forwardServer,
      ),
      TransportProtocol.direct,
    );
    expect(
      resolveDeviceProtocol(
        connectedProtocol: null,
        device: device,
        forwardServer: forwardServer,
      ),
      TransportProtocol.webdav,
    );
  });
}
