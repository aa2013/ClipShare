class AppUpdateSettings {
  ///忽略更新的版本
  final String? ignoreUpdateVersion;

  ///是否检测 Beta 更新
  final bool checkBetaUpdate;

  const AppUpdateSettings({
    this.ignoreUpdateVersion,
    this.checkBetaUpdate = false,
  });
}
