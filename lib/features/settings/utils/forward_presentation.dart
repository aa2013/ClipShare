import 'package:clipshare/core/settings/forward/forward_server_status.dart';
import 'package:clipshare/core/settings/forward/forward_way.dart';
import 'package:clipshare/l10n/l10n.dart';
import 'package:material_ui/material_ui.dart';

/// 概览中转入口的状态文案：未配置方式或未启用时显示未启用，否则显示当前中转状态。
String forwardOverviewStatusText({
  required ForwardWay way,
  required bool enabled,
  required ForwardServerStatus status,
}) {
  if (way == .none || !enabled) {
    return l10n.settingsOverviewForwardClosed;
  }
  return status.label;
}

/// 概览中转入口的状态颜色：未启用使用中性色，启用后跟随中转状态色。
Color forwardOverviewStatusColor({
  required ForwardWay way,
  required bool enabled,
  required ForwardServerStatus status,
}) {
  if (way == .none || !enabled) {
    return Colors.blueGrey;
  }
  return status.color;
}
