import 'package:clipshare/shared/enums/history_content_type.dart';
import 'package:clipshare/shared/extensions/context_extension.dart';
import 'package:clipshare/shared/widgets/base/tiny_segmented_control.dart';
import 'package:flutter/material.dart';

/// 历史内容类型分段选择器。
class FilterTypeSegmented extends StatelessWidget {
  final ValueChanged<HistoryContentType> onSelected;
  final HistoryContentType selectedType;

  const FilterTypeSegmented({
    super.key,
    required this.onSelected,
    this.selectedType = HistoryContentType.all,
  });

  @override
  Widget build(BuildContext context) {
    final theme = context.currentTheme;
    final isDarkMode = context.isDarkMode;
    final selectedBackgroundColor = isDarkMode ? theme.colorScheme.primary.withValues(alpha: 0.42) : const Color(0xFFDCEAF5);
    final selectedColor = isDarkMode ? theme.colorScheme.onSurface : const Color(0xFF2F5F7D);
    final unselectedColor = theme.colorScheme.onSurface.withValues(alpha: isDarkMode ? 0.72 : 0.64);
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: TinySegmentedControl(
        options: HistoryContentType.filterable
            .map(
              (e) => MouseRegion(
                cursor: SystemMouseCursors.click,
                child: Text(e.label),
              ),
            )
            .toList(),
        backgroundColor: Colors.transparent,
        selectedBackgroundColor: selectedBackgroundColor,
        selectedColor: selectedColor,
        unselectedColor: unselectedColor,
        contentPadding: const EdgeInsets.symmetric(vertical: 4, horizontal: 8),
        selectedIndex: HistoryContentType.filterable.indexOf(selectedType),
        onSelected: (int index) {
          final type = HistoryContentType.filterable[index];
          onSelected(type);
        },
      ),
    );
  }
}
