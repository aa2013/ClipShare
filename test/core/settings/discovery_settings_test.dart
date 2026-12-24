import 'package:clipshare/core/constants/network_constants.dart' as net;
import 'package:clipshare/core/settings/discovery/discovery_settings_provider.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('调试构建默认发现端口为正式端口减一，正式构建使用原端口', () {
    expect(resolveDefaultDiscoveryPort(debugMode: true), net.port - 1);
    expect(resolveDefaultDiscoveryPort(debugMode: false), net.port);
  });
}
