import 'package:clipshare_ui/clipshare_ui.dart';
import 'package:material_ui/material_ui.dart';

import '../extensions/theme_mode_extension.dart';

/// 主题模式选择：UI 库下拉选择器。
class ThemeModeSelector extends StatelessWidget {
  final ThemeMode value;
  final ValueChanged<ThemeMode> onChanged;

  const ThemeModeSelector({
    super.key,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return CSelect<ThemeMode>(
      value: value,
      options: [
        for (final mode in ThemeMode.values)
          CSelectOption(
            value: mode,
            label: mode.label,
            icon: Icon(_iconFor(mode)),
          ),
      ],
      onChanged: onChanged,
    );
  }

  /// 主题模式对应的菜单图标。
  IconData _iconFor(ThemeMode mode) {
    switch (mode) {
      case ThemeMode.light:
        return Icons.light_mode_outlined;
      case ThemeMode.dark:
        return Icons.dark_mode_outlined;
      case ThemeMode.system:
        return Icons.brightness_auto_outlined;
    }
  }
}
