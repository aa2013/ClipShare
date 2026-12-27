import 'package:clipshare/shared/utils/sensitive_content_detector.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('SensitiveContentDetector', () {
    test('flags password manager sources by appId or appName', () {
      final byId = SensitiveContentDetector.check(
        content: 'ordinary text',
        sourceAppId: 'com.bitwarden.desktop',
      );
      expect(byId.isSensitive, isTrue);
      expect(byId.reason, SensitiveContentReason.passwordManagerSource);

      final byName = SensitiveContentDetector.check(
        content: 'ordinary text',
        sourceAppName: '1Password 8',
      );
      expect(byName.isSensitive, isTrue);
      expect(byName.reason, SensitiveContentReason.passwordManagerSource);
    });

    test('flags PEM and PGP private keys', () {
      final rsa = SensitiveContentDetector.check(
        content: '-----BEGIN RSA PRIVATE KEY-----\nMIIEowIBAAKCAQEA\n-----END RSA PRIVATE KEY-----',
      );
      expect(rsa.isSensitive, isTrue);
      expect(rsa.reason, SensitiveContentReason.privateKey);

      final pgp = SensitiveContentDetector.check(
        content: '-----BEGIN PGP PRIVATE KEY BLOCK-----\nabcdef',
      );
      expect(pgp.isSensitive, isTrue);
      expect(pgp.reason, SensitiveContentReason.privateKey);
    });

    test('flags high-confidence API tokens and Bearer headers', () {
      // Assemble synthetic tokens at runtime to avoid triggering secret scanners.
      final samples = [
        ['ghp', '1234567890abcdefghijklmnopQRSTUV'].join('_'),
        ['github', 'pat', '11AAAAAA0000000000000000', 'abcdefghijklmnopqrstuvwxyz'].join('_'),
        ['sk', 'proj', '1234567890abcdefghijklmnopqrstuv'].join('-'),
        ['AKIA', 'IOSFODNN7EXAMPLE'].join(),
        ['xoxb', '123456789012', '1234567890123', 'abcdefghijklmnop'].join('-'),
        ['Bearer', 'abcdefghijklmnopqrstuvwxyz123456'].join(' '),
      ];
      for (final token in samples) {
        final res = SensitiveContentDetector.check(content: token);
        expect(res.isSensitive, isTrue, reason: 'Expected sensitive for $token');
        expect(res.reason, SensitiveContentReason.apiToken);
      }
    });

    test('flags standalone JWT and allows normal text/URLs', () {
      const jwt = 'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.'
          'eyJzdWIiOiIxMjM0NTY3ODkwIiwibmFtZSI6IkRlbW8ifQ.'
          'SflKxwRJSMeKKF2QT4fwpMeJf36POk6yJV_adQssw5c';
      final res = SensitiveContentDetector.check(content: jwt);
      expect(res.isSensitive, isTrue);
      expect(res.reason, SensitiveContentReason.jwtToken);

      expect(
        SensitiveContentDetector.check(content: 'https://github.com/aa2013/ClipShare')
            .isSensitive,
        isFalse,
      );
      expect(
        SensitiveContentDetector.check(content: 'Hello, ClipShare M3!')
            .isSensitive,
        isFalse,
      );
    });

    test('redactForLog hides secret contents completely', () {
      final fakeSecret = ['ghp', '1234567890abcdefghijklmnopQRSTUV'].join('_');
      final redacted = SensitiveContentDetector.redactForLog(fakeSecret);
      expect(redacted, '<redacted:apiToken>');
      expect(redacted.contains('ghp_'), isFalse);
      expect(SensitiveContentDetector.redactForLog('hello world'), 'hello world');
    });
  });
}
