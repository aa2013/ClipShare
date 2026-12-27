part of 'app_theme.dart';


// 前景色，对应浅色背景上的文字、图标、强调文字
const _lightForegroundColor = Color(0xFF1B252C);

// 输入框填充色
const _lightInputFillColor = Color(0xFFE5E8EF);

/// 验证码输入框（Pinput）主题，格子填充色与浅色输入框一致。
///
/// [Pinput] 的六个状态主题不做字段级合并，只要给定 [defaultPinTheme]，
/// 未单独指定的聚焦、已输入、错误等状态都会回落到它，因此这里一套即可覆盖全部状态。
const lightPinTheme = PinTheme(
  width: pinInputBoxSize,
  height: pinInputBoxSize,
  textStyle: TextStyle(
    fontSize: pinInputFontSize,
    fontWeight: FontWeight.w600,
    color: _lightForegroundColor,
  ),
  decoration: BoxDecoration(
    color: _lightInputFillColor,
    borderRadius: BorderRadius.all(Radius.circular(pinInputBoxCornerRadius)),
  ),
);

final lightThemeData = CTheme.light(
  config: _themeConfig,
).copyWith(
  pageTransitionsTheme: _pageTransitionsTheme,
  tooltipTheme: _buildTooltipTheme(
    _themeConfig.lightColors,
    _themeConfig.lightShadows,
  ),
);
