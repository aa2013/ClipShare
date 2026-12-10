import 'package:clipshare/l10n/app_language.dart';
import 'package:clipshare/shared/extensions/context_extension.dart';
import 'package:clipshare_ui/clipshare_ui.dart';
import 'package:material_ui/material_ui.dart';

/// 语言选择：UI 库下拉选择器。
class LanguageSelector extends StatelessWidget {
  final AppLanguage value;
  final ValueChanged<AppLanguage> onChanged;

  const LanguageSelector({
    super.key,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return CSelect<AppLanguage>(
      value: value,
      options: [
        for (final language in AppLanguage.selectableValues)
          CSelectOption(
            value: language,
            label: language.label,
            icon: _LanguageBadge(language: language),
          ),
      ],
      onChanged: onChanged,
    );
  }
}

/// 菜单项内的语言徽标：跟随系统用图标，其余展示语言缩写。
class _LanguageBadge extends StatelessWidget {
  final AppLanguage language;

  const _LanguageBadge({required this.language});

  @override
  Widget build(BuildContext context) {
    final theme = context.currentTheme;
    final background = theme.colorScheme.onSurface.withValues(
      alpha: context.isDarkMode ? 0.14 : 0.08,
    );
    final foreground = theme.colorScheme.onSurface.withValues(alpha: 0.78);
    return Container(
      width: 20,
      height: 20,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(5),
      ),
      child: language.isAuto
          ? Icon(
              Icons.language_rounded,
              size: 14,
              color: foreground,
            )
          : Text(
              language.badgeText!,
              style: TextStyle(
                color: foreground,
                fontSize: language.badgeFontSize - 4,
                fontWeight: FontWeight.w700,
              ),
            ),
    );
  }
}