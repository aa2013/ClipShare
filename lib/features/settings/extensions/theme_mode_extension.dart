import 'package:clipshare/l10n/l10n.dart';
import 'package:material_ui/material_ui.dart';

extension ThemeModeExtension on ThemeMode {
  /// 当前语言下的主题模式名称。
  String get label {
    switch (this) {
      case ThemeMode.system:
        return l10n.themeAuto;
      case ThemeMode.light:
        return l10n.themeLight;
      case ThemeMode.dark:
        return l10n.themeDark;
      }
  }
}
