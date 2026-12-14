import 'package:clipshare/l10n/l10n_global.dart';
import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';

/// 桌面独立弹窗的类型。
enum PopupKind {
  /// 历史记录弹窗，内容为历史页。
  history,

  /// 文件发送弹窗，内容为待发文件与接收设备选择。
  send;

  String get title {
    switch (this) {
      case history:
        return l10n.historyPageTitle;
      case send:
        return l10n.sendFiles;
    }
  }
}
