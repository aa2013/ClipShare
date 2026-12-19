import 'package:clipshare/core/constants/platform_constants.dart';
import 'package:clipshare/core/platform/desktop/window/window_provider.dart';
import 'package:clipshare/core/runtime/app_state/app_state_provider.dart';
import 'package:clipshare/core/services/device/local_device_info_provider.dart';
import 'package:clipshare/core/startup/app_startup_provider.dart';
import 'package:clipshare/features/file_transfer/providers/external_file_entry_provider.dart';
import 'package:clipshare/routing/app_routes.dart';
import 'package:clipshare/shared/constants/assets.dart';
import 'package:clipshare/shared/utils/log.dart';
import 'package:clipshare_ui/clipshare_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

class SplashPage extends ConsumerStatefulWidget {
  const SplashPage({super.key});

  @override
  ConsumerState<SplashPage> createState() => _SplashPageState();
}

class _SplashPageState extends ConsumerState<SplashPage> {
  static const tag = 'SplashPage';

  /// 标记启动成功后的跳转是否已经触发，避免监听回调重复执行页面替换。
  bool _hasNavigated = false;

  @override
  void initState() {
    super.initState();
    //先激活外部文件事件消费，保证启动期到达的系统分享/打开文件事件必有消费者
    ref.read(externalFileEntryProvider);
    ref.listenManual<AsyncValue<void>>(appStartupProvider, _handleStartupChanged);
  }

  /// 启动完成后统一切到引导页或主页面；失败状态交给当前页面展示错误即可。
  Future<void> _handleStartupChanged(AsyncValue<void>? previous, AsyncValue<void> next) async {
    if (next case AsyncError(:final error, :final stackTrace)) {
      logger.error(tag, error, stackTrace);
    }
    if (_hasNavigated || next is! AsyncData<void>) {
      return;
    }
    final localDeviceInfo = await ref.read(localDeviceInfoProvider.future);
    var shouldUserGuide = false;
    //首次启动
    if (localDeviceInfo.firstSetup) {
      // 引导步骤的组装依赖启动预加载的配置，此处等待完成后再决定落地页面。
      // final bootstrap = await ref.read(guideBootstrapProvider.future);
      if (!mounted || _hasNavigated) {
        return;
      }
      shouldUserGuide = isAndroid;
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) {
        return;
      }
      _hasNavigated = true;
      context.replaceNamed(
        shouldUserGuide ? AppRoutes.userGuide.name : AppRoutes.home.name,
      );
      final appStateNotifier = ref.read(appStateProvider.notifier);
      appStateNotifier.updateInitStatus(.uiReady);
    });
    // 启动完成回调发生在帧外，detached 生命周期需主动提交一帧执行上面的路由回调。
    _scheduleDetachedAndroidFrame();
  }

  /// 服务无 Activity 拉起 Android 引擎时，启动收尾在预热帧之后完成。
  /// detached 生命周期不会调度普通帧，需强制提交一帧以推进启动流程。
  void _scheduleDetachedAndroidFrame() {
    final lifecycleState = WidgetsBinding.instance.lifecycleState;
    if (!isAndroid || lifecycleState != AppLifecycleState.detached) {
      return;
    }
    WidgetsBinding.instance.scheduleForcedFrame();
  }

  @override
  Widget build(BuildContext context) {
    final startup = ref.watch(appStartupProvider);
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: SafeArea(
        child: switch (startup) {
          AsyncLoading() => _buildLoadingWidget(),
          AsyncData() => _buildLoadingWidget(),
          AsyncError(:final error, :final stackTrace) => _buildErrorWidget(
            error,
            stackTrace,
          ),
        },
      ),
    );
  }

  /// 初始化完成前继续展示启动页，避免路由替换前出现空白闪烁。
  Widget _buildLoadingWidget() {
    return Center(
      child: Image.asset(
        logoPngPath,
        width: 100,
        height: 100,
      ),
    );
  }

  /// 启动失败时保留当前错误展示，便于桌面端直接复制异常详情排查问题。
  Widget _buildErrorWidget(dynamic err, dynamic stack) {
    if (isDesktop) {
      // 启动失败可能发生在窗口显示之前，先把主窗口拉起来，错误才可见。
      final windowService = ref.read(windowProvider.notifier);
      windowService.showApp();
    }
    return Padding(
      padding: const EdgeInsets.all(10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            children: [
              Text('Initialization failed! Error: $err'),
              CIconButton(
                tooltip: 'Copy error detail',
                size: .sm,
                onPressed: () {
                  Clipboard.setData(ClipboardData(text: '$err\n$stack'));
                },
                icon: const Icon(
                  Icons.copy,
                  color: Colors.blueGrey,
                  size: 15,
                ),
              ),
            ],
          ),
          Expanded(
            child: SingleChildScrollView(
              child: Text(stack.toString()),
            ),
          ),
        ],
      ),
    );
  }
}
