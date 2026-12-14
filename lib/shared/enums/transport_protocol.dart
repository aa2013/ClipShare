import 'package:clipshare/l10n/l10n_global.dart';

enum TransportProtocol {
  direct,
  server,
  webdav,
  s3;

  bool get isSocket => this == direct || this == server;

  bool get isStorage => this == webdav || this == s3;

  String get label {
    return switch (this) {
      .direct => l10n.directConnect,
      .server => l10n.deviceProtocolRelay,
      .webdav => l10n.deviceProtocolWebdav,
      .s3 => l10n.deviceProtocolS3,
    };
  }
}
