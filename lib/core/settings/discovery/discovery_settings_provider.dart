import 'package:clipshare/core/constants/network_constants.dart' as net;
import 'package:clipshare/core/extensions/ref_extension.dart';
import 'package:flutter/foundation.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import 'discovery_settings.dart';

part 'discovery_settings_provider.g.dart';

/// 默认设备发现端口：调试构建使用正式端口减一，避免本机调试实例与正式版互相发现冲突。
int resolveDefaultDiscoveryPort({required bool debugMode}) {
  return debugMode ? net.port - 1 : net.port;
}

@Riverpod(keepAlive: true)
Future<DiscoverySettings> discoverySettings(Ref ref) async {
  final cfg = await ref.configDaoAsync;
  return DiscoverySettings(
    port: await cfg.getConfigByKey(.port, resolveDefaultDiscoveryPort(debugMode: kDebugMode)),
    allowDiscovery: await cfg.getConfigByKey(.allowDiscover, true),
    onlyForwardMode: await cfg.getConfigByKey(.onlyForwardMode, false),
    onlyManualDiscoverySubNet: await cfg.getConfigByKey(.onlyManualDiscoverySubNet, true),
    noDiscoveryIfs: await cfg.getConfigByKey(
      .noDiscoveryIfs,
      [],
      convert: (content) => content.split(',').where(((item) => item.isNotEmpty)).toList(),
    ),
  );
}
