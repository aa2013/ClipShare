/// 历史卡片双击模式。
enum HistoryCardDoubleTapMode {
  /// 不启用双击。
  none,

  /// 双击复制并粘贴到上一个窗口（弹窗未开启单击粘贴时）。
  copyAndPaste,

  /// 双击打开文件或复制内容（移动端主窗口）。
  copyOrOpenFile,
}

/// 解析历史卡片双击模式。
///
/// 弹窗在未开启单击粘贴时双击复制并粘贴；主窗口仅移动端启用双击打开文件或复制。
HistoryCardDoubleTapMode resolveHistoryCardDoubleTapMode({
  required bool popup,
  required bool desktopPlatform,
  required bool selectMode,
  required bool clickToPaste,
}) {
  if (selectMode) {
    return .none;
  }
  if (popup) {
    return clickToPaste ? .none : .copyAndPaste;
  }
  return desktopPlatform ? .none : .copyOrOpenFile;
}
