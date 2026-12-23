import 'package:clipshare/core/database/tables/app_info.dart';
import 'package:clipshare/core/database/tables/device.dart';
import 'package:clipshare/l10n/l10n.dart';
import 'package:clipshare_ui/clipshare_ui.dart';
import 'package:material_ui/material_ui.dart';

/// 来源选择项内的应用图标边长。
const double sourcePickerIconSize = 24;

/// 按设备分组构造来源选择项。
///
/// [devices] 决定分组顺序（调用方通常传本机置首的列表），来源中出现但未在
/// [devices] 内的设备追加到末尾；[deviceIconOf] 为空时不渲染分组图标；
/// [iconBuilder] 为空时直接渲染来源自带图标字节。
/// 选项 key 使用 appId：来源筛选与规则来源都以 appId 为粒度，同一应用出现
/// 在多个设备分组时勾选状态保持同步。
List<CPickerGroup> buildSourcePickerGroups({
  required List<AppInfo> sources,
  required List<Device> devices,
  IconData? Function(String devId)? deviceIconOf,
  Widget Function(AppInfo app)? iconBuilder,
}) {
  final appsByDev = <String, List<AppInfo>>{};
  for (final app in sources) {
    appsByDev.putIfAbsent(app.devId, () => []).add(app);
  }
  for (final apps in appsByDev.values) {
    apps.sort((a, b) => a.name.compareTo(b.name));
  }
  final deviceByGuid = {for (final dev in devices) dev.guid: dev};
  // 已知设备按传入顺序在前，未知来源设备按出现顺序补在末尾
  final orderedGuids = [
    for (final dev in devices)
      if (appsByDev.containsKey(dev.guid)) dev.guid,
    for (final guid in appsByDev.keys)
      if (!deviceByGuid.containsKey(guid)) guid,
  ];
  return [
    for (final guid in orderedGuids)
      _buildGroup(
        guid: guid,
        device: deviceByGuid[guid],
        apps: appsByDev[guid]!,
        deviceIconOf: deviceIconOf,
        iconBuilder: iconBuilder,
      ),
  ];
}

/// 构造单个设备分组；未知设备按未知文案展示且不带图标。
CPickerGroup _buildGroup({
  required String guid,
  required Device? device,
  required List<AppInfo> apps,
  required IconData? Function(String devId)? deviceIconOf,
  Widget Function(AppInfo app)? iconBuilder,
}) {
  final iconData = device == null ? null : deviceIconOf?.call(guid);
  return CPickerGroup(
    key: guid,
    title: device?.displayName ?? l10n.unknown,
    icon: iconData == null ? null : Icon(iconData),
    options: [
      for (final app in apps)
        CPickerOption(
          key: app.appId,
          label: app.name,
          sub: app.appId.isEmpty ? null : app.appId,
          icon: _buildOptionIcon(app, iconBuilder),
        ),
    ],
  );
}

/// 构造来源选项图标；调用方未提供构建器时直接展示来源图标字节。
Widget _buildOptionIcon(AppInfo app, Widget Function(AppInfo app)? iconBuilder) {
  final builder = iconBuilder;
  if (builder != null) {
    return builder(app);
  }
  return Image.memory(
    app.iconBytes,
    width: sourcePickerIconSize,
    height: sourcePickerIconSize,
  );
}
