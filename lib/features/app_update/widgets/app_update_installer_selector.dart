import 'package:clipshare/core/runtime/app_update/utils/app_update_installer.dart';
import 'package:clipshare/l10n/l10n.dart';
import 'package:clipshare/shared/extensions/context_extension.dart';
import 'package:clipshare/shared/widgets/base/single_group_chip.dart';
import 'package:material_ui/material_ui.dart';

/// 桌面安装包类型选择，状态由更新窗口持有。
class AppUpdateInstallerSelector extends StatelessWidget {
  final List<String> types;
  final ValueNotifier<String?> selectedType;

  const AppUpdateInstallerSelector({super.key, required this.types, required this.selectedType});

  @override
  Widget build(BuildContext context) {
    final theme = context.currentTheme;
    return ValueListenableBuilder<String?>(
      valueListenable: selectedType,
      builder: (context, value, child) => Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Text(l10n.selectInstallerType,
              style: theme.textTheme.labelMedium?.copyWith(fontWeight: FontWeight.w600)),
          ),
          Wrap(
            spacing: 5,
            runSpacing: 5,
            children: types.map((type) => SingleGroupChip(
              text: type,
              isSelected: type == value,
              onTap: () => selectedType.value = type,
            )).toList(),
          ),
          if (value == AppUpdateInstaller.zipExtension)
            Padding(
              padding: const EdgeInsets.only(top: 5),
              child: Text(l10n.updateFromZipTips, style: theme.textTheme.labelMedium),
            ),
        ],
      ),
    );
  }
}
