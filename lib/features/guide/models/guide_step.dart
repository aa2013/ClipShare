import 'package:clipshare/core/constants/app_constants.dart';
import 'package:clipshare/l10n/l10n.dart';
import 'package:material_ui/material_ui.dart';

/// 引导步骤标识与展示描述。
///
/// 文案在 build 时按当前语言解析，从而跟随语言切换刷新。
enum GuideStep {
  /// 悬浮窗权限，Android 10 及以上系统后台读取剪贴板依赖该权限。
  floatPermission(Icons.filter_none_rounded),

  /// 存储权限，同步图片与文件时需要。
  storagePermission(Icons.storage_outlined, skippable: true),

  /// 工作模式选择，决定 Android 端以何种环境监听剪贴板。
  workingMode(Icons.developer_mode),

  /// 通知权限，前台服务依赖通知保持存活。
  notificationPermission(Icons.notifications_active_outlined),

  /// 电池优化白名单，降低被系统后台回收的概率。
  batteryOptimization(Icons.battery_saver_outlined, skippable: true),

  /// 引导结束页。
  finish(Icons.check_circle);

  /// 步骤图标。
  final IconData icon;

  /// 是否允许在未完成时跳过。
  ///
  /// 不可跳过的步骤必须先完成授权才能前进。
  final bool skippable;

  const GuideStep(this.icon, {this.skippable = false});

  /// 当前语言下的标题。
  String get titleText => switch (this) {
    .floatPermission => l10n.floatPermGuideTitle,
    .storagePermission => l10n.storagePermGuideTitle,
    .workingMode => l10n.selectWorkMode,
    .notificationPermission => l10n.notificationPermGuideTitle,
    .batteryOptimization => l10n.batteryOptimization,
    .finish => l10n.completed,
  };

  /// 当前语言下的说明文案。
  String get descriptionText => switch (this) {
    .floatPermission => l10n.floatPermGuideDesc(appName),
    .storagePermission => l10n.storagePermGuideDesc,
    .workingMode => l10n.selectWorkMode,
    .notificationPermission => l10n.notificationPermGuideDesc,
    .batteryOptimization => l10n.batteryOptimizationPermGuideDesc,
    .finish => l10n.completedGuideDesc,
  };
}
