import 'package:clipshare/l10n/l10n_global.dart';

/// 桌面独立弹窗的类型。
enum PopupKind {
  /// 历史记录弹窗，内容为历史页。
  history,

  /// 文件发送弹窗，内容为待发文件与接收设备选择。
  send,

  /// 托盘右键菜单弹窗，内容为应用主题样式的托盘菜单。
  trayMenu;

  /// 是否使用自绘标题栏的常规弹窗外壳；托盘菜单无标题栏。
  bool get usesTitleBar {
    switch (this) {
      case history:
      case send:
        return true;
      case trayMenu:
        return false;
    }
  }

  String get title {
    switch (this) {
      case history:
        return l10n.historyPageTitle;
      case send:
        return l10n.sendFiles;
      case trayMenu:
        return 'ClipShare';
    }
  }

  /// 显示弹窗时是否应激活窗口。
  ///
  /// 历史弹窗需要不抢焦点地显示，避免打断当前应用输入；其余弹窗显示后直接聚焦。
  bool get autoFocusOnShow => this != .history;

  /// 失焦关闭是否由全局外部点击监听驱动。
  ///
  /// 不激活显示的弹窗不是系统焦点窗口，收不到原生失焦事件，
  /// 只能靠全局监听鼠标按下后判定点击落在弹窗之外。
  bool get usesOutsideClickWatch => !autoFocusOnShow;
}
