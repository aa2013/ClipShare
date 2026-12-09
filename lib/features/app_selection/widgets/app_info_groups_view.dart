import 'package:clipshare/core/database/tables/app_info.dart';
import 'package:clipshare/shared/extensions/list_extension.dart';
import 'package:clipshare/shared/widgets/base/empty_content.dart';
import 'package:clipshare_ui/clipshare_ui.dart';
import 'package:flutter/material.dart';

/// chip 内应用图标尺寸，与 chips 行图标规格保持一致。
const _chipIconSize = 16.0;

/// 已选来源按设备分组展示；点击 chip 可切换选中状态。
class AppInfoGroupsView extends StatelessWidget {
  final List<AppInfo> appInfos;
  final void Function(AppInfo app)? onPress;
  final String Function(String) loadDevName;

  const AppInfoGroupsView({
    super.key,
    required this.appInfos,
    required this.onPress,
    required this.loadDevName,
  });

  @override
  Widget build(BuildContext context) {
    final groups = appInfos.groupBy((item) => item.devId);
    if (appInfos.isEmpty) {
      return const EmptyContent(size: 40);
    }
    return Column(
      children: groups.keys.map((devId) {
        final appList = groups[devId]!;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsetsGeometry.only(bottom: 8),
              child: DefaultTextStyle.merge(
                style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Colors.blueGrey),
                child: Row(
                  children: [
                    const Text('#'),
                    const SizedBox(width: 5),
                    Text(loadDevName(devId)),
                  ],
                ),
              ),
            ),
            Wrap(
              direction: Axis.horizontal,
              children: [
                for (var app in appList)
                  Container(
                    margin: const EdgeInsets.only(right: 5, bottom: 5),
                    child: CChip(
                      onTap: () => onPress?.call(app),
                      selected: true,
                      label: app.name,
                      leading: Image.memory(
                        app.iconBytes,
                        width: _chipIconSize,
                        height: _chipIconSize,
                      ),
                    ),
                  ),
              ],
            ),
          ],
        );
      }).toList(),
    );
  }
}
