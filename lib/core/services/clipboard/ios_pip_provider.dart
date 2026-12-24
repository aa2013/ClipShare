import 'package:clipshare/core/constants/app_constants.dart';
import 'package:clipshare/core/constants/platform_constants.dart';
import 'package:clipshare/core/settings/float/float_window_settings_provider.dart';
import 'package:clipshare/shared/utils/file_util.dart';
import 'package:clipshare/shared/utils/log.dart';
import 'package:clipshare_clipboard_listener/clipboard_manager.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// iOS 画中画悬浮窗启动器。
///
/// 集中处理默认示例视频复制与画中画启停，供启动恢复与设置页共用。
class IosPipLauncher {
  const IosPipLauncher();

  static const _tag = 'IosPipLauncher';

  /// 复制默认示例视频并启动画中画悬浮窗，返回原生调用结果。
  Future<bool> start() async {
    final tempPath = await FileUtil.copyAssetToTemp(iosPIPDefaultVideoPath);
    final result = await clipboardManager.startPIP(tempPath);
    logger.debug(_tag, 'start pip $result');
    return result;
  }

  /// 停止画中画悬浮窗，返回原生调用结果。
  Future<bool> stop() async {
    final result = await clipboardManager.stopPIP();
    logger.debug(_tag, 'stop pip $result');
    return result;
  }
}

/// iOS 画中画启动器 Provider。
final iosPipLauncherProvider = Provider<IosPipLauncher>((ref) => const IosPipLauncher());

/// iOS 启动时按画中画开关恢复画中画悬浮窗。
///
/// [iosPlatform] 指定平台判定，缺省取当前平台。
Future<void> restoreIosPipOnStartup(Ref ref, {bool? iosPlatform}) async {
  final ios = iosPlatform ?? isIOS;
  if (!ios) {
    return;
  }
  final floatSettings = await ref.read(floatWindowSettingsProvider.future);
  if (!floatSettings.enablePIP) {
    return;
  }
  final launcher = ref.read(iosPipLauncherProvider);
  await launcher.start();
}
