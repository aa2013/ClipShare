
import 'package:clipshare/l10n/l10n.dart';
import 'package:flutter/material.dart';

/// 中转能力的对外展示状态。
enum ForwardServerStatus { initializing, connecting, connected, disconnected }

extension ForwardServerStatusExt on ForwardServerStatus {
  Color get color {
    switch (this) {
      case ForwardServerStatus.initializing:
        return Colors.amber;
      case ForwardServerStatus.connecting:
        return Colors.lime;
      case ForwardServerStatus.connected:
        return Colors.green;
      case ForwardServerStatus.disconnected:
        return Colors.grey;
    }
  }

  String get label {
    switch (this) {
      case ForwardServerStatus.initializing:
        return l10n.initializing;
      case ForwardServerStatus.connecting:
        return l10n.connecting;
      case ForwardServerStatus.connected:
        return l10n.connected;
      case ForwardServerStatus.disconnected:
        return l10n.disconnected;
    }
  }
}
