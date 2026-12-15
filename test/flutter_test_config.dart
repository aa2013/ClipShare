import 'dart:async';

import 'package:clipshare/core/constants/platform_constants.dart';
// ignore: implementation_imports
import 'package:flutter/src/foundation/_features.dart';

import 'helpers/native_drag_channel_mocks.dart';

/// 测试入口：在测试主体运行前关闭 Windows 桌面 windowing。
///
/// flutter_tester 进程不加载 flutter_windows.dll，windowing 开启时
/// WidgetsBinding 初始化会解析 InternalFlutterWindows_WindowManager_Initialize
/// 并直接失败；测试不依赖多窗口能力，这里统一关闭。
Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  if (isWindows) {
    // ignore: invalid_use_of_internal_member
    isWindowingEnabled = false;
  }
  mockNativeDragChannels();
  await testMain();
}
