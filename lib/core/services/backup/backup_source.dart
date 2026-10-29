import 'package:clipshare/l10n/l10n.dart';

/// 备份文件存储位置
enum BackupSource {
  unknown,
  local,
  s3,
  webdav;

  String get label {
    switch (this) {
      case BackupSource.local:
        return l10n.local;
      case BackupSource.s3:
        return l10n.s3;
      case BackupSource.webdav:
        return 'WebDAV';
      case BackupSource.unknown:
        return l10n.unknown;
    }
  }
}
