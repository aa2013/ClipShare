import 'dart:io';

import 'package:clipshare/shared/extensions/string_extension.dart';

const windowsDirSeparate = '\\';

String get dirSeparate => Platform.isWindows ? windowsDirSeparate : unixDirSeparate;

final isAndroid = Platform.isAndroid;
final isWindows = Platform.isWindows;
final isLinux = Platform.isLinux;
final isMacOS = Platform.isMacOS;
final isIOS = Platform.isIOS;
final isDesktop = isWindows || isMacOS || isLinux;
final isMobile = !isDesktop;

/// 当前平台是否使用自绘标题栏（隐藏系统标题栏）。
bool get isUseCustomTitleBar => isDesktop && !isMacOS;

/// 临时分支：主窗口是否沿用 runner 建立的原生窗口与隐式视图。
///
/// 仅 Linux 为 true。X11 上引擎把合成器用的 platform OpenGL 上下文与 GDK 的 GLX
/// 上下文混在同一线程，Dart 侧再创建一个 FlView 会让 glXMakeContextCurrent
/// 返回 BadAccess 并直接结束进程（flutter/flutter#186577）。修复 PR #198295 只进了
/// master，未进入 3.50 稳定版；引擎修复后删除本标识与全部引用分支即可整体回归统一路径
/// （搜索 useRunnerMainWindow）。
bool get useRunnerMainWindow => isLinux;

String get startupExecutablePath {
  if (Platform.isLinux) {
    final appImagePath = Platform.environment['APPIMAGE'];
    if (appImagePath != null && appImagePath.isNotEmpty) {
      return appImagePath;
    }
  }
  return Platform.resolvedExecutable;
}
