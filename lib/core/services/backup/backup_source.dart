import 'package:clipshare/l10n/l10n.dart';

/// 备份文件存储位置
enum BackupSource {
  unknown,
  local,
  s3,
  webdav;

  String get label {
    switch (this) {
      case .local:
        return l10n.local;
      case .s3:
        return l10n.s3;
      case .webdav:
        return 'WebDAV';
      case .unknown:
        return l10n.unknown;
    }
  }
}
