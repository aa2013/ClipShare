import 'dart:async';

import 'package:clipshare/app.dart';
import 'package:clipshare/core/constants/platform_constants.dart';
import 'package:clipshare/core/database/app_database.dart';
import 'package:clipshare/core/database/app_database_provider.dart';
import 'package:clipshare/core/platform/desktop/window/window_provider.dart';
import 'package:clipshare/core/runtime/app_state/app_state.dart';
import 'package:clipshare/core/runtime/app_state/app_state_provider.dart';
import 'package:clipshare/core/settings/app_paths/app_paths.dart';
import 'package:clipshare/core/settings/app_paths/app_paths_provider.dart';
import 'package:clipshare/core/settings/material/material_effects_settings.dart';
import 'package:clipshare/core/settings/material/material_effects_settings_provider.dart';
import 'package:clipshare/core/settings/preference/appearance_settings_provider.dart';
import 'package:clipshare/l10n/app_language.dart';
import 'package:clipshare/shared/widgets/base/startup_error_view.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

/// 跳过真实平台初始化的应用状态替身。
class _FakeAppStateNotifier extends AppStateNotifier {
  @override
  AppState build() => const AppState();
}

/// 记录主窗口显示调用的窗口服务替身。
class _RecordingWindowNotifier extends WindowNotifier {
  bool shown = false;

  @override
  void build() {}

  @override
  void showApp() {
    shown = true;
  }
}

/// 根组件测试的公共替换：根路径与数据库保持加载态，语言与窗口服务使用替身。
List<Override> _baseOverrides(_RecordingWindowNotifier window) {
  return [
    appPathsProvider.overrideWith((ref) => Completer<AppPaths>().future),
    appDbProvider.overrideWith((ref) => Completer<AppDatabase>().future),
    languageProvider.overrideWith((ref) async => AppLanguage.auto),
    appStateProvider.overrideWith(() => _FakeAppStateNotifier()),
    windowProvider.overrideWith(() => window),
  ];
}

void main() {
  testWidgets('材质效果 Provider 失败时展示错误页并拉起桌面主窗口', (tester) async {
    final window = _RecordingWindowNotifier();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          ..._baseOverrides(window),
          materialEffectsSettingsProvider.overrideWith((ref) async => throw StateError('material effects failed')),
          appThemeProvider.overrideWith((ref) async => ThemeMode.light),
        ],
        child: const ClipShareApp(),
      ),
    );
    await tester.pump();

    expect(find.textContaining('material effects failed'), findsOneWidget);
    if (isDesktop) {
      expect(window.shown, isTrue);
    }
  });

  testWidgets('启动主题 Provider 失败时展示错误页并拉起桌面主窗口', (tester) async {
    final window = _RecordingWindowNotifier();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          ..._baseOverrides(window),
          materialEffectsSettingsProvider.overrideWith((ref) async => const MaterialEffectsSettings()),
          appThemeProvider.overrideWith((ref) async => throw StateError('theme failed')),
        ],
        child: const ClipShareApp(),
      ),
    );
    await tester.pump();
    await tester.pump();

    expect(find.textContaining('theme failed'), findsOneWidget);
    if (isDesktop) {
      expect(window.shown, isTrue);
    }
  });

  testWidgets('启动错误视图展示错误详情并支持复制', (tester) async {
    final calls = <MethodCall>[];
    final messenger = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      calls.add(call);
      return null;
    });
    addTearDown(() => messenger.setMockMethodCallHandler(SystemChannels.platform, null));

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SafeArea(
            child: StartupErrorView(
              error: StateError('startup boom'),
              stackTrace: StackTrace.fromString('stack-line'),
            ),
          ),
        ),
      ),
    );

    expect(find.textContaining('startup boom'), findsOneWidget);
    expect(find.text('stack-line'), findsOneWidget);
    await tester.tap(find.byIcon(Icons.copy));
    final copyCall = calls.firstWhere((call) => call.method == 'Clipboard.setData');
    expect((copyCall.arguments as Map)['text'], 'Bad state: startup boom\nstack-line');
  });
}
