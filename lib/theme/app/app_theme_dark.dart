part of 'app_theme.dart';

const _darkNoneBorderInputColor = Color(0xFF182128);

// 前景色，对应深色背景上的文字、图标、强调文字
const _darkForegroundColor = Color(0xFFE5EEF4);

// 验证码输入框的格子填充色，需比弹窗背景色亮一档，否则格子边界与背景贴合
const _darkPinFillColor = Color(0xFF23303A);

/// 验证码输入框（Pinput）主题，格子填充色比弹窗背景色亮一档。
///
/// [Pinput] 的六个状态主题不做字段级合并，只要给定 [defaultPinTheme]，
/// 未单独指定的聚焦、已输入、错误等状态都会回落到它，因此这里一套即可覆盖全部状态。
const darkPinTheme = PinTheme(
  width: pinInputBoxSize,
  height: pinInputBoxSize,
  textStyle: TextStyle(
    fontSize: pinInputFontSize,
    fontWeight: FontWeight.w600,
    color: _darkForegroundColor,
  ),
  decoration: BoxDecoration(
    color: _darkPinFillColor,
    borderRadius: BorderRadius.all(Radius.circular(pinInputBoxCornerRadius)),
  ),
);

final darkThemeData = CTheme.dark(
  config: _themeConfig,
).copyWith(
  pageTransitionsTheme: _pageTransitionsTheme,
  tooltipTheme: _buildTooltipTheme(
    _themeConfig.darkColors,
    _themeConfig.darkShadows,
  ),
);