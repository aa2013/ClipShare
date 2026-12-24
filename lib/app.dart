import 'dart:async';

import 'package:animated_theme_switcher/animated_theme_switcher.dart';
import 'package:clipshare/core/constants/app_constants.dart';
import 'package:clipshare/core/constants/platform_constants.dart';
import 'package:clipshare/core/database/app_database_provider.dart';
import 'package:clipshare/core/extensions/context_extension.dart';
import 'package:clipshare/core/platform/android/android_notification_listener_provider.dart';
import 'package:clipshare/core/platform/channels/android/android_channel_provider.dart';
import 'package:clipshare/core/platform/desktop/window/main_window_visibility_provider.dart';
import 'package:clipshare/core/platform/desktop/window/window_provider.dart';
import 'package:clipshare/core/runtime/app_state/app_state_provider.dart';
import 'package:clipshare/core/services/permission/permission_info_provider.dart';
import 'package:clipshare/core/services/rules/rules_provider.dart';
import 'package:clipshare/core/settings/app_paths/app_paths_provider.dart';
import 'package:clipshare/core/settings/material/material_effects_settings.dart';
import 'package:clipshare/core/settings/material/material_effects_settings_provider.dart';
import 'package:clipshare/core/settings/preference/appearance_settings_provider.dart';
import 'package:clipshare/features/app_update/widgets/app_update_listener.dart';
import 'package:clipshare/features/popup_window/widgets/app_windows_host.dart';
import 'package:clipshare/l10n/l10n.dart';
import 'package:clipshare/l10n/l10n_provider.dart';
import 'package:clipshare/routing/router.dart';
import 'package:clipshare/shared/extensions/context_extension.dart';
import 'package:clipshare/shared/utils/log.dart';
import 'package:clipshare/shared/utils/toast.dart';
import 'package:clipshare/shared/widgets/base/app_scroll_behavior.dart';
import 'package:clipshare/shared/widgets/base/app_theme_switcher.dart';
import 'package:clipshare/shared/widgets/base/app_ticker_gate.dart';
import 'package:clipshare/shared/widgets/base/startup_error_view.dart';
import 'package:clipshare_ui/clipshare_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'app_window_frame.dart';
import 'theme/app/app_theme.dart';
import 'theme/app/material_effects_scope.dart';

class ClipShareApp extends ConsumerStatefulWidget {
  const ClipShareApp({super.key});

  @override
  ConsumerState<ClipShareApp> createState() => _ClipShareAppState();
}

class _ClipShareAppState extends ConsumerState<ClipShareApp> {
  static const _tag = 'ClipShareApp';

  late final Future<ThemeMode> _initialThemeModeFuture;
  AppLifecycleListener? _lifecycleListener;

  /// 是否已按启动主题应用过系统栏样式；之后由主题切换与预览页自行维护。
  bool _initialSystemBarsApplied = false;

  /// 根 Provider 启动失败是否已执行日志与显示主窗口等一次性兜底处理。
  bool _startupErrorHandled = false;

  @override
  void initState() {
    super.initState();
    // 启动主题只读取一次，避免设置页刷新主题配置时重建根组件并打断主题动画。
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
          if (isAndroid) {
            // 回到前台校准通知监听与无障碍授权，权限被回收时提示授权
            unawaited(_syncAndroidFeatures());
          }
        }
      },
    );
    // 冷启动进入 UI 后补一次 Android 能力校准；冷启动的 resumed 早于初始化完成，无法在那里弹授权引导
    ref.listenManual(appStateProvider.select((state) => state.initStatus), (previous, next) {
      if (!isAndroid || next != .uiReady || previous == .uiReady) {
        return;
      }
      unawaited(_syncAndroidFeatures());
    }, fireImmediately: true);
  }

  /// 串行校准 Android 通知监听与无障碍授权，避免多个授权引导弹窗重叠。
  Future<void> _syncAndroidFeatures() async {
    final notificationListener = ref.read(androidNotificationListenerProvider.notifier);
    await notificationListener.syncListeningState(showPermissionDialog: true);
    if (!mounted) {
      return;
    }
    final permissionNotifier = ref.read(permissionInfoProvider.notifier);
    await permissionNotifier.syncAccessibilityPermission(showDialog: true);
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
    // 根级依赖失败时无法进入正常主题壳，直接展示错误页并拉起桌面主窗口。
    if (ref.watch(appPathsProvider) case AsyncError(:final error, :final stackTrace)) {
      return _buildStartupError(error, stackTrace);
    }
    if (ref.watch(appDbProvider) case AsyncError(:final error, :final stackTrace)) {
      return _buildStartupError(error, stackTrace);
    }
    // 材质效果在首帧前必须就绪，避免先按默认全开渲染后再闪变。
    final materialEffectsAsync = ref.watch(materialEffectsSettingsProvider);
    if (materialEffectsAsync case AsyncError(:final error, :final stackTrace)) {
      return _buildStartupError(error, stackTrace);
    }
    final materialEffects = materialEffectsAsync.value;
    if (materialEffects == null) {
      return const SizedBox.shrink();
    }
    const title = appName;
    return FutureBuilder<ThemeMode>(
      future: _initialThemeModeFuture,
      builder: (context, snapshot) {
        if (snapshot.error case final error?) {
          return _buildStartupError(error, snapshot.stackTrace ?? StackTrace.current);
        }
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

  /// 根 Provider 失败时展示启动错误页；桌面端确保主窗口从隐藏状态显示出来。
  Widget _buildStartupError(Object error, StackTrace stackTrace) {
    if (!_startupErrorHandled) {
      _startupErrorHandled = true;
      logger.error(_tag, error, stackTrace);
      if (isDesktop) {
        // build 阶段不直接操作窗口可见性，推迟到错误页首帧渲染后显示主窗口
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted) {
            return;
          }
          ref.read(windowProvider.notifier).showApp();
        });
      }
    }
    return StartupErrorApp(error: error, stackTrace: stackTrace);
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
        scrollBehavior: const AppScrollBehavior(),
        builder: (BuildContext context, Widget? child) {
          return ToastScope(
            controller: toastController,
            child: AppThemeSwitcher(
              child: AppMaterialEffectsScope(
                settings: materialEffects,
                // 背景快照边界包裹整个窗口内容（含舞台背景），
                // 捕获时再按根 Overlay 区域裁到浮层坐标空间。
                // The snapshot boundary wraps the whole window content including
                // the stage backdrop; capture crops to the root Overlay area so it
                // shares the overlay coordinate space.
                child: CBackdropSnapshotBoundary(
                  child: CMeshBackground(
                    // 主窗口隐藏/最小化时只关闭主窗口内容的 Ticker。
                    // TickerMode 的继承不受 LookupBoundary 隔离，包在外层会穿过
                    // AppWindowsHost 的视图槽关掉弹窗窗口的动画。
                    child: AppWindowsHost(
                      child: AppTickerGate(
                        windowVisible: windowVisible,
                        child: AppWindowFrame(
                          title: title,
                          toastController: toastController,
                          child: AppUpdateListener(
                            child: child ?? const SizedBox.shrink(),
                          ),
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
    return context.isPlatformDarkMode
        ? darkThemeData
        : lightThemeData;
  }
}
