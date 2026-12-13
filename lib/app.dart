import 'dart:async';
import 'dart:ui';

import 'package:animated_theme_switcher/animated_theme_switcher.dart';
import 'package:clipshare/core/constants/app_constants.dart';
import 'package:clipshare/core/extensions/context_extension.dart';
import 'package:clipshare/core/platform/channels/android/android_channel_provider.dart';
import 'package:clipshare/core/platform/desktop/window/main_window_visibility_provider.dart';
import 'package:clipshare/core/runtime/app_state/app_state_provider.dart';
import 'package:clipshare/core/services/rules/rules_provider.dart';
import 'package:clipshare/core/settings/material/material_effects_settings.dart';
import 'package:clipshare/core/settings/material/material_effects_settings_provider.dart';
import 'package:clipshare/core/settings/quick/quick_settings_provider.dart';
import 'package:clipshare/features/app_update/widgets/app_update_listener.dart';
import 'package:clipshare/l10n/l10n.dart';
import 'package:clipshare/l10n/l10n_provider.dart';
import 'package:clipshare/routing/router.dart';
import 'package:clipshare/shared/extensions/context_extension.dart';
import 'package:clipshare/shared/utils/toast.dart';
import 'package:clipshare/shared/widgets/base/app_theme_switcher.dart';
import 'package:clipshare/shared/widgets/base/app_ticker_gate.dart';
import 'package:clipshare_ui/clipshare_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'app_title_layout.dart';
import 'theme/app/app_theme.dart';
import 'theme/app/material_effects_scope.dart';

class ClipShareApp extends ConsumerStatefulWidget {
  const ClipShareApp({super.key});

  @override
  ConsumerState<ClipShareApp> createState() => _ClipShareAppState();
}

class _ClipShareAppState extends ConsumerState<ClipShareApp> {
  late final Future<ThemeMode> _initialThemeModeFuture;
  AppLifecycleListener? _lifecycleListener;

  /// 是否已按启动主题应用过系统栏样式；之后由主题切换与预览页自行维护。
  bool _initialSystemBarsApplied = false;

  @override
  void initState() {
    super.initState();
    // 启动主题只读取一次，避免设置页刷新 quickSettingsProvider 时重建根组件并打断主题动画。
    _initialThemeModeFuture = ref.read(appThemeProvider.future);
    // 先进入系统栏透明沉浸，系统栏图标明暗待启动主题确定后再应用。
    enterImmersiveSystemBars();
    // 回到前台时校验短信同步能力；放根组件可规避规则页在手机小屏下不常驻导致监听失效。
    _lifecycleListener = AppLifecycleListener(
      onResume: () {
        // Activity 可能在后台重建并丢失系统栏沉浸设置，回到前台时重新进入。
        enterImmersiveSystemBars();
        final appStateNotifier = ref.read(appStateProvider);
        if (appStateNotifier.initStatus == .initialized) {
          final rulesExecutor = ref.read(rulesExecutorProvider.notifier);
          rulesExecutor.ensureSmsSyncReady(showDialog: true);
        }
      },
    );
  }

  @override
  void dispose() {
    _lifecycleListener?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final uiLocale = ref.watch(uiLocaleProvider);
    // 触发翻译对象写入全局 l10n，供非 context 的调用点使用。
    ref.watch(appLocalizationsProvider);
    // 材质效果在首帧前必须就绪，避免先按默认全开渲染后再闪变。
    final materialEffects = ref.watch(materialEffectsSettingsProvider).value;
    if (materialEffects == null) {
      return const SizedBox.shrink();
    }
    const title = appName;
    return FutureBuilder<ThemeMode>(
      future: _initialThemeModeFuture,
      builder: (context, snapshot) {
        final initialThemeMode = snapshot.data;
        if (initialThemeMode == null) {
          return const SizedBox.shrink();
        }
        return _buildApp(
          context: context,
          uiLocale: uiLocale,
          title: title,
          initialThemeMode: initialThemeMode,
          materialEffects: materialEffects,
        );
      },
    );
  }

  /// 构建应用根主题壳；启动主题来自持久化配置，运行中切换继续交给 ThemeSwitcher 动画处理。
  Widget _buildApp({
    required BuildContext context,
    required Locale uiLocale,
    required String title,
    required ThemeMode initialThemeMode,
    required MaterialEffectsSettings materialEffects,
  }) {
    // 主窗口可见性由原生窗口事件维护；隐藏或最小化时全局停掉 Ticker。
    final windowVisible = ref.watch(mainWindowVisibilityProvider);
    final initialTheme = _resolveInitialTheme(context, initialThemeMode);
    if (!_initialSystemBarsApplied) {
      // 引擎创建 Activity 时会把状态栏设为半透明深色，启动后按初始主题覆盖为透明沉浸样式。
      _initialSystemBarsApplied = true;
      unawaited(applySystemUIOverlayStyle(initialTheme.brightness));
    }
    return ThemeProvider(
      initTheme: initialTheme,
      child: MaterialApp.router(
        title: title,
        locale: uiLocale,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        routerConfig: appRouter,
        themeMode: initialThemeMode,
        theme: lightThemeData,
        darkTheme: darkThemeData,
        scrollBehavior: _ScrollBehavior(),
        builder: (BuildContext context, Widget? child) {
          // 窗口隐藏/最小化时统一关闭 Ticker，停掉全应用无限动画与依赖 TickerMode 的计时器。
          return AppTickerGate(
            windowVisible: windowVisible,
            child: AppThemeSwitcher(
              child: AppMaterialEffectsScope(
                settings: materialEffects,
                child: RepaintBoundary(
                  child: CMeshBackground(
                    child: AppTitleBarLayout(
                      title: [
                        const SizedBox(width: 5),
                        logoImg,
                        const SizedBox(width: 5),
                        Text(
                          title,
                          style: const TextStyle(fontSize: 12),
                        ),
                      ],
                      child: AppUpdateListener(
                        child: Stack(
                          children: [
                            child ?? const SizedBox.shrink(),
                            // 大屏顶部、小屏底部，随窗口尺寸切换。
                            SafeArea(
                              child: CToastHost(
                                controller: toastController,
                                alignment: context.isCompactScreen
                                    ? Alignment.bottomCenter
                                    : Alignment.topCenter,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              onThemeChanged: () async {
                final appTheme = await ref.read(appThemeProvider.future);
                if (appTheme != ThemeMode.system) {
                  return;
                }
                WidgetsBinding.instance.addPostFrameCallback((_) {
                  context.updateTheme(context.isPlatformDarkMode);
                  final androidChannel = ref.read(androidChannelProvider.notifier);
                  androidChannel.setHistoryFloatThemeMode(ThemeMode.system);
                });
              },
            ),
          );
        },
      ),
    );
  }

  /// 根据持久化主题模式解析启动主题，确保 ThemeProvider 首帧使用用户上次选择的主题。
  ThemeData _resolveInitialTheme(BuildContext context, ThemeMode mode) {
    if (mode == ThemeMode.dark) {
      return darkThemeData;
    }
    if (mode == ThemeMode.light) {
      return lightThemeData;
    }
    final platformBrightness = context.platformBrightness;
    return platformBrightness == Brightness.dark
        ? darkThemeData
        : lightThemeData;
  }
}

//解决 Windows 端 SingleChildScrollView 无法水平滚动的问题
//https://stackoverflow.com/questions/72528980/horizontal-singlechildscrollview-not-working-inside-a-column-on-windows
class _ScrollBehavior extends MaterialScrollBehavior {
  // Override behavior methods like buildOverscrollIndicator and buildScrollbar
  @override
  Set<PointerDeviceKind> get dragDevices => {
    ...super.dragDevices,
    PointerDeviceKind.mouse,
  };
}
