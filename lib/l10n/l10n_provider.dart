import 'dart:ui';

import 'package:clipshare/core/settings/quick/quick_settings_provider.dart';
import 'package:clipshare/l10n/app_language.dart';
import 'package:clipshare/l10n/l10n_global.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'gen/app_localizations.dart';

/// 当前应用界面语言（已解析系统语言，供 MaterialApp 使用）。
final uiLocaleProvider = Provider<Locale>((ref) {
  final language = ref.watch(languageProvider).when(
    data: (lang) => lang,
    loading: () => AppLanguage.auto,
    error: (_, __) => AppLanguage.auto,
  );
  final deviceLocale = PlatformDispatcher.instance.locale;
  return language.resolveLocale(deviceLocale);
});

/// 当前生效的翻译对象，写入全局 [l10n] 供无 context 调用点使用。
final appLocalizationsProvider = Provider<AppLocalizations>((ref) {
  final locale = ref.watch(uiLocaleProvider);
  final value = lookupAppLocalizations(locale);
  l10n = value;
  return value;
});
