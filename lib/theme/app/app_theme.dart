import 'package:clipshare/core/constants/platform_constants.dart';
import 'package:clipshare/shared/constants/ui_constants.dart';
import 'package:clipshare_ui/clipshare_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pinput/pinput.dart';

part 'app_theme_light.dart';

part 'app_theme_dark.dart';

/// Windows 平台主题统一字体：系统自带微软雅黑，避免 CTheme 默认字体回退到
/// Segoe UI 后中文观感变化。todo 应该跟随语言和配置变化（自定义字体？）
const _windowsFontFamily = 'Microsoft YaHei';

/// CTheme 公共配置：Windows 强制微软雅黑，其他平台沿用 CTheme 默认字体。
final _themeConfig = CThemeConfig.standard.copyWith(
  fontFamily: isWindows ? _windowsFontFamily : null,
);

final _baseNoneBorderInputDecoration = InputDecoration(
  isDense: true,
  filled: true,
  hoverColor: Colors.transparent,
  border: OutlineInputBorder(
    borderRadius: BorderRadius.circular(8), // 8px 圆角
    borderSide: BorderSide.none, // 无边框线
  ),
  enabledBorder: OutlineInputBorder(
    borderRadius: BorderRadius.circular(8),
    borderSide: BorderSide.none,
  ),
  focusedBorder: OutlineInputBorder(
    borderRadius: BorderRadius.circular(8),
    borderSide: BorderSide.none,
  ),
);
