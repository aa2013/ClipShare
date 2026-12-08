
import 'package:clipshare/l10n/l10n.dart';

enum ObjStorageType {
  aliyunOss,
  s3;

  String get displayName {
    switch (this) {
      case .aliyunOss:
        return l10n.aliyunOss;
      case .s3:
        return l10n.standardS3Protocol;
    }
  }
}
