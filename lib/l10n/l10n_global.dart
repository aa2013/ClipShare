import 'dart:ui';

import 'gen/app_localizations.dart';

/// 当前生效的翻译对象。
///
/// 语言配置加载完成与切换语言时由 appLocalizationsProvider 重新赋值。
/// 首次访问若发生在配置就绪前，按英语兜底，避免启动早期崩溃；
/// [lookupAppLocalizations] 对不支持的语言会抛错，不能直接传设备语言。
AppLocalizations l10n = lookupAppLocalizations(const Locale('en'));
