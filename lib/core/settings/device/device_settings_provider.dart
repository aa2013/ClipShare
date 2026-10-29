import 'package:clipshare/core/database/app_database_provider.dart';
import 'package:clipshare/core/settings/device/device_settings.dart';
import 'package:clipshare/shared/enums/config_key.dart';
import 'package:clipshare/shared/utils/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import 'device_paried_filter_status.dart';

part 'device_settings_provider.g.dart';

/// DH 密钥派生使用的固定盐值。
///
/// 与对端设备共享，改动会导致握手密钥不一致。
const _dhKeyDerivationSalt = 'clipshare.coclyun.top';

/// DH 密钥派生的迭代次数。
const _dhKeyDerivationIterations = 100_000;

/// DH 密钥派生的输出长度。
const _dhKeyDerivationKeyLength = 32;

/// PBKDF2 同步派生，作为 [compute] 的入口在独立 isolate 执行。
String _deriveDhAesKeySync(String rawKey) {
  return CryptoUtil.pbkdf2WithHmacSHA256(
    rawKey,
    _dhKeyDerivationSalt,
    _dhKeyDerivationIterations,
    _dhKeyDerivationKeyLength,
  );
}

/// 将用户配置的原始密钥派生为握手使用的 AES 密钥。
///
/// [rawKey] 为空时返回 null，表示握手参数不加密。
Future<String?> _deriveDhAesKey(String? rawKey) async {
  if (rawKey == null || rawKey.isEmpty) {
    return null;
  }
  return compute(_deriveDhAesKeySync, rawKey);
}

@Riverpod(keepAlive: true)
Future<DeviceSettings> deviceSettings(Ref ref) async {
  final db = await ref.watch(appDbProvider.future);
  final cfg = db.configDao;
  final pairedStatusFilter = await cfg.getConfigByKey(
    ConfigKey.devicePairedStatusFilter,
    DevicePairedStatusFilter.all,
    convert: DevicePairedStatusFilter.parse,
  );
  //配置项保存原始密钥，握手使用派生后的 AES 密钥
  final rawDhKey = await cfg.getConfigByKey<String?>(ConfigKey.dhEncryptKey, null);
  final dhAesKey = await _deriveDhAesKey(rawDhKey);
  final customName = await cfg.getConfigByKey<String?>(ConfigKey.localName, null);
  return DeviceSettings(
    pairedStatusFilter: pairedStatusFilter,
    dhAesKey: dhAesKey,
    customName: customName,
  );
}
