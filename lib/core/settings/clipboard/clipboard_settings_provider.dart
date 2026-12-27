import 'package:clipshare/core/constants/app_constants.dart';
import 'package:clipshare/core/constants/platform_constants.dart';
import 'package:clipshare/core/extensions/ref_extension.dart';
import 'package:clipshare/core/settings/clipboard/clipboard_settings.dart';
import 'package:clipshare/shared/utils/log.dart';
import 'package:clipshare_clipboard_listener/enums.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'clipboard_settings_provider.g.dart';

const _tag = 'clipboardSettingsProvider';

/// 读取剪贴板相关配置。
@Riverpod(keepAlive: true)
Future<ClipboardSettings> clipboardSettings(Ref ref) async {
  final configDao = await ref.configDaoAsync;
  return ClipboardSettings(
    sourceRecord: await configDao.getConfigByKey(.sourceRecord, isDesktop),
    sendBroadcastOnAdd: await configDao.getConfigByKey(
      .sendBroadcastOnAdd,
      false,
    ),
    isExcludeFormat: await configDao.getConfigByKey(.excludeFormat, true),
    enableSensitiveContentFilter: await configDao.getConfigByKey(
      .enableSensitiveContentFilter,
      true,
    ),
    recordMaxLength: await configDao.getConfigByKey(
      .recordMaxLength,
      200000,
    ),
    workingMode: await configDao.getConfigByKey(
      .workingMode,
      EnvironmentType.none,
      convert: _parseEnvironmentType,
    ),
    listeningWay: await configDao.getConfigByKey(
      .clipboardListeningWay,
      ClipboardListeningWay.logs,
      convert: _parseClipboardListeningWay,
    ),
  );
}

/// Android 10 以下系统固定使用 pre10 剪贴板监听模式，未选择工作模式时写入默认值并等待配置重建。
///
/// [androidPlatform] 指定平台判定，缺省取当前平台。
Future<void> ensureLegacyWorkingMode(
  Ref ref,
  double androidOsVersion, {
  bool? androidPlatform,
}) async {
  final android = androidPlatform ?? isAndroid;
  if (!android || androidOsVersion >= minAndroidVersionForWorkMode) {
    return;
  }
  final settings = await ref.read(clipboardSettingsProvider.future);
  if (settings.workingMode != EnvironmentType.none) {
    return;
  }
  final configDao = await ref.configDaoAsync;
  await configDao.addOrUpdate(
    .workingMode,
    EnvironmentType.androidPre10.name,
  );
  final _ = await ref.refresh(clipboardSettingsProvider.future);
}

/// 解析 Android 剪贴板工作环境，非法配置回退到未选择状态。
EnvironmentType _parseEnvironmentType(String value) {
  try {
    return EnvironmentType.values.byName(value);
  } catch (err, stack) {
    logger.error(_tag, err, stack);
    return EnvironmentType.none;
  }
}

/// 解析 Android 剪贴板监听方式，非法配置回退到系统日志方式。
ClipboardListeningWay _parseClipboardListeningWay(String value) {
  try {
    return ClipboardListeningWay.values.byName(value);
  } catch (err, stack) {
    logger.error(_tag, err, stack);
    return ClipboardListeningWay.logs;
  }
}
