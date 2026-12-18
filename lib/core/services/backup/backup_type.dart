import 'package:clipshare/l10n/l10n.dart';
import 'package:collection/collection.dart';

/// 备份项类型，filename 为备份包内对应的文件名
enum BackupType {
  config('config.bin'),
  appInfo('appInfo.bin'),
  device('device.bin'),
  history('history.bin'),
  historyTag('historyTag.bin'),
  operationRecord('operationRecord.bin'),
  operationSync('operationSync.bin'),
  rule('rule.bin'),
  scriptModule('scriptModule.bin'),
  script('script.bin'),
  version('version.json');

  final String filename;

  const BackupType(this.filename);

  /// 按枚举名查找备份项
  static BackupType? getValue(String name) => BackupType.values.firstWhereOrNull((e) => e.name == name);

  String get label {
    switch (this) {
      case .config:
        return l10n.backupTypeConfig;
      case .appInfo:
        return l10n.backupTypeAppInfo;
      case .device:
        return l10n.backupTypeDevice;
      case .history:
        return l10n.backupTypeHistory;
      case .historyTag:
        return l10n.backupTypeHistoryTag;
      case .operationRecord:
        return l10n.backupTypeOperationRecord;
      case .operationSync:
        return l10n.backupTypeOperationSync;
      case .rule:
        return l10n.rules;
      case .scriptModule:
        return l10n.scriptModules;
      case .script:
        return l10n.scripts;
      case .version:
        return l10n.version;
    }
  }
}
