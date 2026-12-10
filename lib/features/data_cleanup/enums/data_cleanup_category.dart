import 'package:clipshare/l10n/l10n.dart';

/// 数据清理页的分类：手动清理 / 设备记录清理 / 自动清理。
enum DataCleanupCategory {
  manual,
  records,
  auto;

  /// 当前语言下的分类名。
  String get label {
    return switch (this) {
      .manual => l10n.manualClean,
      .records => l10n.deviceRecordsClean,
      .auto => l10n.autoCleanConfigTitle,
    };
  }
}
