enum SensitiveContentReason {
  none,
  privateKey,
  apiToken,
  jwtToken,
  passwordManagerSource,
}

class SensitiveContentCheckResult {
  final bool isSensitive;
  final SensitiveContentReason reason;

  const SensitiveContentCheckResult._(this.isSensitive, this.reason);

  const SensitiveContentCheckResult.safe()
      : this._(false, SensitiveContentReason.none);

  const SensitiveContentCheckResult.sensitive(SensitiveContentReason reason)
      : this._(true, reason);
}

/// Pure-Dart detector for high-confidence secrets and password-manager sources.
/// Prevents accidental persistence or logging of keys, tokens, and JWTs.
class SensitiveContentDetector {
  static const List<String> _passwordManagerTokens = [
    '1password',
    'bitwarden',
    'keepass',
    'keepassxc',
    'enpass',
    'lastpass',
    'dashlane',
    'roboform',
    'passbolt',
    'protonpass',
    'nordpass',
    'keeper',
  ];

  static final RegExp _privateKeyRegex = RegExp(
    r'-----BEGIN (?:[A-Z0-9 ]+ )?(?:PRIVATE KEY|PGP PRIVATE KEY BLOCK)-----',
  );

  static final RegExp _githubTokenRegex = RegExp(
    r'\b(?:ghp|gho|ghu|ghs|ghr)_[A-Za-z0-9]{20,}\b|\bgithub_pat_[A-Za-z0-9_]{22,}\b',
  );

  static final RegExp _skTokenRegex = RegExp(
    r'\bsk-(?:proj-|ant-|live_|test_)?[A-Za-z0-9_-]{20,}\b',
  );

  static final RegExp _awsKeyRegex = RegExp(
    r'\b(?:AKIA|ASIA)[0-9A-Z]{16}\b',
  );

  static final RegExp _slackTokenRegex = RegExp(
    r'\bxox[baprs]-[A-Za-z0-9-]{16,}\b',
  );

  static final RegExp _bearerTokenRegex = RegExp(
    r'^Bearer\s+[A-Za-z0-9\-._~+/]+=*$',
    caseSensitive: false,
  );

  static final RegExp _jwtRegex = RegExp(
    r'^eyJ[A-Za-z0-9_-]{8,}\.eyJ[A-Za-z0-9_-]{8,}\.[A-Za-z0-9_-]{8,}$',
  );

  static SensitiveContentCheckResult check({
    required String content,
    String? sourceAppId,
    String? sourceAppName,
  }) {
    if (_isPasswordManagerSource(sourceAppId) ||
        _isPasswordManagerSource(sourceAppName)) {
      return const SensitiveContentCheckResult.sensitive(
        SensitiveContentReason.passwordManagerSource,
      );
    }

    final trimmed = content.trim();
    if (trimmed.isEmpty) {
      return const SensitiveContentCheckResult.safe();
    }

    if (_privateKeyRegex.hasMatch(trimmed)) {
      return const SensitiveContentCheckResult.sensitive(
        SensitiveContentReason.privateKey,
      );
    }

    if (_jwtRegex.hasMatch(trimmed)) {
      return const SensitiveContentCheckResult.sensitive(
        SensitiveContentReason.jwtToken,
      );
    }

    if (_githubTokenRegex.hasMatch(trimmed) ||
        _skTokenRegex.hasMatch(trimmed) ||
        _awsKeyRegex.hasMatch(trimmed) ||
        _slackTokenRegex.hasMatch(trimmed) ||
        _isStandaloneBearerToken(trimmed)) {
      return const SensitiveContentCheckResult.sensitive(
        SensitiveContentReason.apiToken,
      );
    }

    return const SensitiveContentCheckResult.safe();
  }

  static String redactForLog(String content, {int maxPreview = 40}) {
    final res = check(content: content);
    if (res.isSensitive) {
      return '<redacted:${res.reason.name}>';
    }
    if (content.length <= maxPreview) {
      return content;
    }
    return content.substring(0, maxPreview);
  }

  static bool _isPasswordManagerSource(String? value) {
    if (value == null || value.isEmpty) {
      return false;
    }
    final lower = value.toLowerCase();
    for (final token in _passwordManagerTokens) {
      if (lower.contains(token)) {
        return true;
      }
    }
    return false;
  }

  static bool _isStandaloneBearerToken(String value) {
    if (value.contains('\n') || value.contains('\r')) {
      return false;
    }
    if (!_bearerTokenRegex.hasMatch(value)) {
      return false;
    }
    final parts = value.split(RegExp(r'\s+'));
    return parts.length == 2 && parts[1].length >= 20;
  }
}
