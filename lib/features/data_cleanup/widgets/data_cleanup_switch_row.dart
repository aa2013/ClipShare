import 'package:clipshare/features/settings/widgets/card/setting_card.dart';
import 'package:clipshare_ui/clipshare_ui.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

/// 数据清理的开关选项行：标题 + 说明 + 右侧开关，仅开关可交互。
class DataCleanupSwitchRow extends StatelessWidget {
  final String title;
  final String description;
  final bool value;
  final ValueChanged<bool> onChanged;

  const DataCleanupSwitchRow({
    super.key,
    required this.title,
    required this.description,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return SettingCard<bool>(
      title: Text(title),
      description: Text(description),
      value: value,
      tappable: false,
      padding: EdgeInsets.symmetric(vertical: context.cSpacings.sp2),
      action: (v) => CSwitch(
        value: v,
        onChanged: (checked) {
          HapticFeedback.mediumImpact();
          onChanged(checked);
          return true;
        },
      ),
    );
  }
}
