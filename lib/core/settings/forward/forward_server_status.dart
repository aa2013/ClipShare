
import 'package:clipshare/l10n/l10n.dart';
import 'package:material_ui/material_ui.dart';

/// 中转能力的对外展示状态。
enum ForwardServerStatus { initializing, connecting, connected, disconnected }

extension ForwardServerStatusExt on ForwardServerStatus {
  Color get color {
    switch (this) {
      case .initializing:
        return Colors.amber;
      case .connecting:
        return Colors.lime;
      case .connected:
        return Colors.green;
      case .disconnected:
        return Colors.grey;
    }
  }

  String get label {
    switch (this) {
      case .initializing:
        return l10n.initializing;
      case .connecting:
        return l10n.connecting;
      case .connected:
        return l10n.connected;
      case .disconnected:
        return l10n.disconnected;
    }
  }
}
