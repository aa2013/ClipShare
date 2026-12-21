import 'package:clipshare/l10n/l10n.dart';

/// 托盘右键菜单的样式。
enum TrayMenuStyle {
  /// 系统原生菜单。
  system,

  /// 应用内弹窗菜单，跟随应用主题渲染。
  appTheme
  ;

  /// 供 CSelect 展示的选项文案。
  String get label {
    switch (this) {
      case .system:
        return l10n.trayMenuStyleFollowSystem;
      case .appTheme:
        return l10n.trayMenuStyleAppTheme;
    }
  }

  /// 从配置字符串解析，未知值回退系统菜单。
  static TrayMenuStyle parse(String value) => TrayMenuStyle.values.firstWhere(
    (e) => e.name == value,
    orElse: () => .system,
  );
}
