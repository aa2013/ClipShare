import 'package:clipshare/core/database/tables/app_info.dart';
import 'package:clipshare/core/database/tables/device.dart';
import 'package:clipshare/features/app_selection/utils/source_picker_groups.dart';
import 'package:clipshare/l10n/l10n.dart';
import 'package:clipshare/shared/utils/dialog.dart';
import 'package:clipshare_ui/clipshare_ui.dart';
import 'package:material_ui/material_ui.dart';

/// 打开来源（应用）选择弹窗。
///
/// 小屏与大屏统一使用居中弹窗；[sources] 按 [devices] 顺序分组展示；
/// [iconBuilder] 用于替换默认的来源图标渲染方式。
/// 确认后返回选中的 appId 集合，取消或直接关闭返回 null。
Future<List<String>?> showSourcePicker(
  BuildContext context, {
  required List<AppInfo> sources,
  required List<Device> devices,
  Set<String> selectedIds = const {},
  bool multiple = true,
  IconData? Function(String devId)? deviceIconOf,
  Widget Function(AppInfo app)? iconBuilder,
}) async {
  final groups = buildSourcePickerGroups(
    sources: sources,
    devices: devices,
    deviceIconOf: deviceIconOf,
    iconBuilder: iconBuilder,
  );
  List<String>? result;
  late final DialogController dialog;
  dialog = dialogManager.open(
    context,
    CPickerDialog(
      open: true,
      title: l10n.pickSource,
      groups: groups,
      multiple: multiple,
      selected: selectedIds.toList(),
      searchHint: l10n.search,
      emptyText: l10n.noMatch,
      cancelText: l10n.dialogCancelText,
      confirmText: l10n.confirm,
      // 只记录结果，由 onClose 统一关闭，避免确认期间提前弹栈
      onCommit: (keys) {
        result = keys;
        return true;
      },
      onClose: () => dialog.close(),
    ),
    // 遮罩与模糊由 CPickerDialog 自身绘制，透明路由遮罩避免叠加变暗
    barrierColor: Colors.transparent,
  );
  await dialog.future;
  return result;
}
