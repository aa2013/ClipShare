import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nativeapi_flutter/nativeapi_flutter.dart';

/// 主窗口原生句柄。
///
/// 桌面端由 `main()` 在启动时解析并通过 override 注入：那时还没有任何弹窗，
/// `WindowManager.getCurrent()` 必定返回主窗口；运行期弹窗获得焦点后
/// `getCurrent()` 会返回弹窗句柄，不能再用来取主窗口。
final mainWindowProvider = Provider<Window?>((ref) => null);
