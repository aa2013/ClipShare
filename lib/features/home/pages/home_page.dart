import 'dart:async';
import 'dart:math';

import 'package:clipshare/core/constants/platform_constants.dart';
import 'package:clipshare/core/platform/desktop/window/window_provider.dart';
import 'package:clipshare/core/services/device/device_provider.dart';
import 'package:clipshare/core/services/device/local_device_info_provider.dart';
import 'package:clipshare/core/services/permission/permission_info_provider.dart';
import 'package:clipshare/core/services/transport/socket/discovery/discovery_provider.dart';
import 'package:clipshare/core/services/transport/storage/storage_provider.dart';
import 'package:clipshare/features/auth/providers/app_lock_provider.dart';
import 'package:clipshare/features/debug/pages/debug_page.dart';
import 'package:clipshare/features/device/pages/device_page.dart';
import 'package:clipshare/features/file_transfer/pages/file_transfer_page.dart';
import 'package:clipshare/features/file_transfer/providers/send_compose_provider.dart';
import 'package:clipshare/features/file_transfer/utils/pending_file_picker.dart';
import 'package:clipshare/features/file_transfer/utils/pending_file_resolver.dart';
import 'package:clipshare/features/file_transfer/widgets/send_compose_dialog.dart';
import 'package:clipshare/features/file_transfer/widgets/send_files_overlay.dart';
import 'package:clipshare/features/history/pages/history_page.dart';
import 'package:clipshare/features/home/pages/home_compact_page.dart';
import 'package:clipshare/features/home/pages/home_wide_page.dart';
import 'package:clipshare/features/home/providers/drawer_provider.dart';
import 'package:clipshare/features/home/providers/home_page_index_provider.dart';
import 'package:clipshare/features/home/providers/navigation_provider.dart';
import 'package:clipshare/features/rules/pages/rules_page.dart';
import 'package:clipshare/features/settings/pages/settings.dart';
import 'package:clipshare/l10n/l10n.dart';
import 'package:clipshare/shared/constants/version_constants.dart';
import 'package:clipshare/shared/extensions/context_extension.dart';
import 'package:clipshare/shared/models/keyboard_shortcut.dart';
import 'package:clipshare/shared/utils/dialog.dart';
import 'package:clipshare/shared/utils/log.dart';
import 'package:clipshare/shared/utils/toast.dart';
import 'package:clipshare/shared/widgets/base/custom_keyboard_listener.dart';
import 'package:clipshare/shared/widgets/drop_veil.dart';
import 'package:clipshare/shared/widgets/external_drop_region.dart';
import 'package:clipshare_ui/clipshare_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

class HomePage extends ConsumerStatefulWidget {
  const HomePage({super.key});

  @override
  ConsumerState<HomePage> createState() => _HomeState();
}

class _HomeState extends ConsumerState<HomePage> {
  static const tag = 'HomePage';

  static const rulesPageKey = Key('rules-page');
  static const notShowCompactPageKeys = [rulesPageKey];

  /// 宽屏悬浮操作按钮距窗口底边距离
  static const wideFloatButtonBottom = 30.0;

  late final List<Widget> pages;

  /// 是否有文件正悬停在窗口上，决定拖入提示层。
  var _dragActive = false;

  /// 宽屏发送弹窗控制器；弹窗关闭后置空。
  DialogController? _sendDialog;

  @override
  void dispose() {
    // 宿主销毁（路由替换、窗口关闭）时同步撤掉弹窗路由，避免残留。
    _closeSendDialog();
    super.dispose();
  }

  @override
  void initState() {
    pages = [
      const HistoryPage(),
      const DevicePage(),
      const FileTransferPage(),
      const RulesPage(key: rulesPageKey),
      const SettingsPage(),
    ];
    assert(() {
      pages.add(const DebugPage());
      return true;
    }());
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final discoveryNotifier = ref.read(discoveryProvider.notifier);
      discoveryNotifier.restartDiscoveryDevices();
      // 启动存储中转（WebDAV/S3）；server/none 模式由 start 内部守卫跳过
      final storageService = ref.read(storageProvider.notifier);
      unawaited(storageService.start());
      // 应用锁：实例化以注册生命周期/亮屏重验监听并同步防截屏状态，随后按配置触发启动锁
      final appLock = ref.read(appLockProvider.notifier);
      unawaited(appLock.maybeLockOnStartup());
      if (isAndroid) {
        // 进入首页后补齐缺失的悬浮窗与通知权限引导
        final permissionNotifier = ref.read(permissionInfoProvider.notifier);
        unawaited(permissionNotifier.requestMissingStartupPermissions());
      }
    });
    // 唯一兼容在线设备时自动选中
    ref.listenManual(deviceProvider, (prev, next) {
      final deviceState = next.value;
      final localDeviceInfo = ref.read(localDeviceInfoProvider).value;
      if (deviceState == null || localDeviceInfo == null) {
        return;
      }
      final devices = deviceState.getCompatibleOnlinePairedList(
        selfVersion: localDeviceInfo.appVersion,
        selfMinVersion: minVersion,
      );
      if (devices.length == 1) {
        final compose = ref.read(sendComposeProvider.notifier);
        compose.selectDevice(devices.first.guid);
      }
    });
    super.initState();
  }

  @override
  Widget build(BuildContext context) {
    final navItems = ref.watch(homeNavigationItemsProvider);
    final compose = ref.watch(sendComposeProvider);
    final composeNotifier = ref.read(sendComposeProvider.notifier);
    final isCompact = context.isCompactScreen;
    List<Widget> showPages;
    Widget content;
    if (isCompact) {
      showPages = pages.where((page) => !notShowCompactPageKeys.contains(page.key)).toList();
      final compactNavItems = navItems.where((item) => item.showInCompact).toList();
      content = HomeCompactPage(
        pages: showPages,
        navItems: compactNavItems,
      );
    } else {
      showPages = pages;
      content = HomeWidePage(pages: showPages);
    }
    // 小屏悬浮按钮抬到悬浮导航条上方，避免压住导航条目。
    final floatButtonBottom = isCompact ? context.compactNavContentInset : wideFloatButtonBottom;
    // 宽屏发送态以居中弹窗承载，遮罩标记变化时同步弹窗开关。
    ref.listen(sendComposeProvider.select((state) => state.overlayVisible), (previous, next) {
      if (next && !isCompact) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted) {
            return;
          }
          _openSendDialog();
        });
      } else if (!next) {
        _closeSendDialog();
      }
    });
    // 整窗拖入面：桌面主窗口按窗口注册原生拖放目标；其他平台不提供拖入。
    final mainWindow = ref.watch(mainWindowProvider);
    final dropArea = Stack(
      children: [
        content,
        if (isCompact && compose.overlayVisible)
          Positioned.fill(
            child: CGlassSurface(
              borderRadius: BorderRadius.circular(12),
              child: SafeArea(
                child: SendFilesOverlay(
                  onPickFiles: _pickFilesForCompose,
                  onSubmit: _sendPendingFiles,
                ),
              ),
            ),
          ),
        if (isCompact)
          Positioned(
            right: 30,
            bottom: floatButtonBottom,
            child: Row(
              children: [
                Visibility(
                  visible: compose.overlayVisible && compose.files.isNotEmpty,
                  child: Container(
                    margin: const EdgeInsets.only(right: 10),
                    child: CTooltip(
                      message: l10n.sendFiles,
                      child: FloatingActionButton(
                        // 首页壳内多处 FAB 常驻同一路由，关闭 Hero tag 避免同 tag 断言。
                        heroTag: null,
                        onPressed: _sendPendingFiles,
                        child: Transform.rotate(
                          angle: -45 * (pi / 180),
                          child: const Icon(Icons.send),
                        ),
                      ),
                    ),
                  ),
                ),
                Visibility(
                  visible: compose.overlayVisible || compose.files.isNotEmpty,
                  child: CTooltip(
                    message: compose.overlayVisible ? l10n.close : l10n.viewPendingFiles,
                    child: FloatingActionButton(
                      heroTag: null,
                      onPressed: () {
                        if (compose.overlayVisible) {
                          composeNotifier.closeOverlay();
                        } else {
                          composeNotifier.openOverlay();
                        }
                      },
                      child: Icon(compose.overlayVisible ? Icons.close : Icons.file_open_rounded),
                    ),
                  ),
                ),
              ],
            ),
          ),
        if (_dragActive) const Positioned.fill(child: DropVeil()),
      ],
    );
    return CustomKeyboardListener(
      shortcuts: [
        KeyboardShortcut(
          physicalKeys: {PhysicalKeyboardKey.escape},
          onTrigger: handleEscapeShortcut,
        ),
      ],
      child: PopScope(
        canPop: !(compose.overlayVisible && isCompact),
        onPopInvokedWithResult: (didPop, result) {
          if (didPop) {
            return;
          }
          // 小屏发送遮罩盖在最上层，优先关闭；宽屏由弹窗路由自行处理返回键。
          if (isCompact && compose.overlayVisible) {
            composeNotifier.closeOverlay();
            return;
          }
        },
        child: mainWindow == null
            ? dropArea
            : ExternalDropRegion(
                window: mainWindow,
                onDragActiveChanged: _setDragActive,
                onDropped: _handleHomeDrop,
                child: dropArea,
              ),
      ),
    );
  }

  /// 处理页面级 Esc 快捷键：小屏优先关闭发送遮罩，其次关闭抽屉。
  void handleEscapeShortcut() {
    final composeNotifier = ref.read(sendComposeProvider.notifier);
    if (context.isCompactScreen && ref.read(sendComposeProvider).overlayVisible) {
      composeNotifier.closeOverlay();
      return;
    }
    final drawer = ref.read(drawerProvider).controller;
    if (!drawer.isEmpty) {
      drawer.popWithAnimation();
      return;
    }
    //todo
    // if (appConfig.isMultiSelectionMode(currentPageController)) {
    //   appConfig.disableMultiSelectionMode(true);
    //   notifyMultiSelectionPopScopeDisable();
    // }
  }

  /// 打开宽屏发送弹窗；已打开或仍处于非小屏时不重复打开。
  void _openSendDialog() {
    if (_sendDialog != null || context.isCompactScreen) {
      return;
    }
    late final DialogController dialog;
    dialog = dialogManager.open(
      context,
      SendComposeDialog(
        onPickFiles: _pickFilesForCompose,
        onSubmit: _sendPendingFiles,
        onCancel: () => dialogManager.closeById(dialog.id),
      ),
      // 遮罩关闭即弹窗关闭，标记状态由弹窗 future 回调同步。
      barrierLabel: l10n.sendFiles,
    );
    _sendDialog = dialog;
    unawaited(
      dialog.future.then((_) {
        if (identical(_sendDialog, dialog)) {
          _sendDialog = null;
        }
        if (!mounted) {
          return;
        }
        // 通过遮罩或返回键关闭时同步关闭标记，保留草稿。
        final composeNotifier = ref.read(sendComposeProvider.notifier);
        if (ref.read(sendComposeProvider).overlayVisible) {
          composeNotifier.closeOverlay();
        }
      }),
    );
  }

  /// 关闭宽屏发送弹窗；弹窗已关闭时无操作。
  void _closeSendDialog() {
    final dialog = _sendDialog;
    if (dialog == null) {
      return;
    }
    _sendDialog = null;
    unawaited(dialog.close());
  }

  /// 切换拖入提示层；状态未变化时不重建。
  void _setDragActive(bool active) {
    if (_dragActive == active) {
      return;
    }
    setState(() => _dragActive = active);
  }

  /// 整窗拖入：解析文件入待发列表并打开遮罩；小屏同时切到传输页承载待发入口。
  Future<void> _handleHomeDrop(List<String> filePaths) async {
    _setDragActive(false);
    if (filePaths.isEmpty) {
      return;
    }
    final result = await resolvePendingFilesFromPaths(filePaths);
    if (!mounted) {
      return;
    }
    if (result.files.isEmpty) {
      return;
    }
    final compose = ref.read(sendComposeProvider.notifier);
    compose.addFiles(result.files);
    if (context.isCompactScreen) {
      final indexNotifier = ref.read(homePageIndexProvider.notifier);
      indexNotifier.set(fileTransferPageIndex);
    }
    compose.openOverlay();
  }

  /// 遮罩内添加文件：解析后入待发列表
  Future<void> _pickFilesForCompose() async {
    final result = await pickPendingFilesFromSystem();
    if (!mounted || result == null) {
      return;
    }
    if (result.failedCount > 0) {
      toast.warn(context, l10n.failedToLoad);
    }
    final compose = ref.read(sendComposeProvider.notifier);
    compose.addFiles(result.files);
  }

  /// 发送全部待发文件到选中设备，成功后清空待发列表并关闭遮罩；
  /// 小屏落到传输页查看队列，宽屏直接打开传输队列弹窗。
  Future<void> _sendPendingFiles() async {
    final composeState = ref.read(sendComposeProvider);
    if (composeState.files.isEmpty) {
      return;
    }
    if (composeState.selectedDevIds.isEmpty) {
      await dialogManager.tips(context, text: l10n.pleaseSelectDevices);
      return;
    }
    final compose = ref.read(sendComposeProvider.notifier);
    bool sent;
    try {
      sent = await compose.submit();
    } catch (err, stack) {
      // 目录无权限或文件已删除时展开/提交可能抛异常，记录日志并提示失败
      logger.error(tag, err, stack);
      if (!mounted) {
        return;
      }
      toast.error(context, l10n.failed);
      return;
    }
    if (!mounted) {
      return;
    }
    // 选中设备全部离线或设备表未就绪时没有入队，保持原来的设备提示。
    if (!sent) {
      await dialogManager.tips(context, text: l10n.pleaseSelectDevices);
      return;
    }
    toast.success(context, l10n.startSendFileToast);
    compose.clearFiles();
    compose.clearDevices();
    compose.closeOverlay();
    if (context.isCompactScreen) {
      final indexNotifier = ref.read(homePageIndexProvider.notifier);
      indexNotifier.set(fileTransferPageIndex);
    }
  }
}
