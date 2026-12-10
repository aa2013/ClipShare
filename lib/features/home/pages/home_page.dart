import 'dart:async';
import 'dart:math';

import 'package:clipshare/core/services/device/device_provider.dart';
import 'package:clipshare/core/services/device/local_device_info.dart';
import 'package:clipshare/core/services/transport/file/file_transfer_provider.dart';
import 'package:clipshare/core/services/transport/socket/discovery/discovery_provider.dart';
import 'package:clipshare/core/services/transport/storage/storage_provider.dart';
import 'package:clipshare/features/auth/providers/app_lock_provider.dart';
import 'package:clipshare/features/debug/pages/debug_page.dart';
import 'package:clipshare/features/device/pages/device_page.dart';
import 'package:clipshare/features/file_transfer/pages/file_transfer_page.dart';
import 'package:clipshare/features/file_transfer/providers/send_compose_provider.dart';
import 'package:clipshare/features/file_transfer/utils/pending_file_resolver.dart';
import 'package:clipshare/features/file_transfer/widgets/send_files_overlay.dart';
import 'package:clipshare/features/file_transfer/widgets/transfer_queue_dialog.dart';
import 'package:clipshare/features/history/pages/history_page.dart';
import 'package:clipshare/features/history/providers/history_search_ui_provider.dart';
import 'package:clipshare/features/home/pages/home_compact_page.dart';
import 'package:clipshare/features/home/pages/home_wide_page.dart';
import 'package:clipshare/features/home/providers/drawer_provider.dart';
import 'package:clipshare/features/home/providers/home_page_index_provider.dart';
import 'package:clipshare/features/home/providers/navigation_provider.dart';
import 'package:clipshare/features/rules/pages/rules_page.dart';
import 'package:clipshare/features/settings/pages/settings.dart';
import 'package:clipshare/l10n/l10n.dart';
import 'package:clipshare/shared/extensions/context_extension.dart';
import 'package:clipshare/shared/models/keyboard_shortcut.dart';
import 'package:clipshare/shared/utils/dialog.dart';
import 'package:clipshare/shared/utils/file_util.dart';
import 'package:clipshare/shared/utils/toast.dart';
import 'package:clipshare/shared/widgets/base/blur_background.dart';
import 'package:clipshare/shared/widgets/base/custom_keyboard_listener.dart';
import 'package:clipshare_ui/clipshare_ui.dart';
import 'package:desktop_drop/desktop_drop.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

class HomePage extends ConsumerStatefulWidget {
  const HomePage({super.key});

  @override
  ConsumerState<HomePage> createState() => _HomeState();
}

class _HomeState extends ConsumerState<HomePage> {
  static const rulesPageKey = Key('rules-page');
  static const notShowCompactPageKeys = [rulesPageKey];

  /// 宽屏悬浮操作按钮距窗口底边距离
  static const wideFloatButtonBottom = 30.0;

  late final List<Widget> pages;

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
    });
    //唯一在线设备时自动选中
    ref.listenManual(deviceProvider, (prev, next) {
      final devices = next.value?.onlineAndPairedList ?? const [];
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
    final deviceState = ref.watch(deviceProvider).value;
    final onlineDevices = deviceState?.onlineAndPairedList ?? const [];
    final isCompact = context.isCompactScreen;
    // 小屏历史搜索页是内联子页面，系统返回优先退出它而不是离开首页。
    final searchOpen = isCompact &&
        ref.watch(historySearchUiProvider.select((state) => state.open));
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
    final floatButtonBottom = isCompact
        ? context.compactNavContentInset
        : wideFloatButtonBottom;
    return CustomKeyboardListener(
      shortcuts: [
        KeyboardShortcut(
          physicalKeys: {PhysicalKeyboardKey.escape},
          onTrigger: handleEscapeShortcut,
        ),
      ],
      child: PopScope(
        canPop: !compose.overlayVisible && !searchOpen,
        onPopInvokedWithResult: (didPop, result) {
          if (didPop) {
            return;
          }
          // 发送遮罩盖在最上层，优先关闭；其次退出历史搜索页。
          if (compose.overlayVisible) {
            composeNotifier.closeOverlay();
            return;
          }
          final searchUi = ref.read(historySearchUiProvider.notifier);
          searchUi.close();
        },
        child: DropTarget(
          onDragDone: (detail) => _handleHomeDrop(detail.files),
          child: Stack(
            children: [
              content,
              if (compose.overlayVisible)
                Positioned.fill(
                  child: BlurBackground(
                    borderRadius: BorderRadius.circular(12),
                    child: SafeArea(
                      child: SendFilesOverlay(
                        devices: onlineDevices,
                        selectedDevIds: compose.selectedDevIds,
                        onToggleDevice: (dev) => composeNotifier.toggleDevice(dev.guid),
                        files: compose.files,
                        onRemoveFile: (file) => composeNotifier.removeFile(file),
                        onAddFiles: _pickFilesForCompose,
                        onClearAll: () => composeNotifier.clearFiles(),
                      ),
                    ),
                  ),
                ),
              Visibility(
                // 宽屏仅遮罩打开时展示关闭钮；小屏额外承接「查看待发文件」入口。
                visible: compose.overlayVisible || (isCompact && compose.files.isNotEmpty),
                child: Positioned(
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
                              onPressed: _sendPendingFiles,
                              child: Transform.rotate(
                                angle: -45 * (pi / 180),
                                child: const Icon(Icons.send),
                              ),
                            ),
                          ),
                        ),
                      ),
                      CTooltip(
                        message: compose.overlayVisible
                            ? '${l10n.close}${context.isCompactScreen ? '' : '(ESC)'}'
                            : l10n.viewPendingFiles,
                        child: FloatingActionButton(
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
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// 处理页面级 Esc 快捷键：优先关闭发送遮罩，其次关闭抽屉与历史搜索页。
  void handleEscapeShortcut() {
    final composeNotifier = ref.read(sendComposeProvider.notifier);
    if (ref.read(sendComposeProvider).overlayVisible) {
      composeNotifier.closeOverlay();
      return;
    }
    final drawer = ref.read(drawerProvider).controller;
    if (!drawer.isEmpty) {
      drawer.popWithAnimation();
      return;
    }
    // 历史搜索页：Esc 等同搜索行返回，丢弃草稿。
    final searchUiState = ref.read(historySearchUiProvider);
    if (searchUiState.open) {
      final searchUi = ref.read(historySearchUiProvider.notifier);
      searchUi.close();
      return;
    }
    //todo
    // if (appConfig.isMultiSelectionMode(currentPageController)) {
    //   appConfig.disableMultiSelectionMode(true);
    //   notifyMultiSelectionPopScopeDisable();
    // }
  }

  /// 整窗拖入：解析文件入待发列表并打开遮罩；小屏同时切到传输页承载待发入口。
  Future<void> _handleHomeDrop(List<DropItem> items) async {
    final result = await resolvePendingFiles(items);
    if (!mounted) {
      return;
    }
    if (result.failedCount > 0) {
      toast.warn(context, l10n.failedToLoad);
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
    final picked = await FileUtil.pickFiles();
    final items = picked.where((f) => f.path != null).map((f) => DropItemFile(f.path!)).toList();
    final result = await resolvePendingFiles(items);
    if (!mounted) {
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
    final pendingFiles = composeState.files;
    if (pendingFiles.isEmpty) {
      return;
    }
    if (composeState.selectedDevIds.isEmpty) {
      await dialogManager.tips(context, text: l10n.pleaseSelectDevices);
      return;
    }
    final deviceState = ref.read(deviceProvider).requireValue;
    final devices = deviceState.onlineAndPairedList
        .where((dev) => composeState.selectedDevIds.contains(dev.guid))
        .map(BaseDeviceInfo.fromDevice)
        .toList();
    final expandedFiles = await expandPendingFiles(pendingFiles);
    final board = ref.read(fileTransferProvider.notifier);
    for (final dev in devices) {
      await board.sendFiles(dev, expandedFiles);
    }
    if (!mounted) {
      return;
    }
    toast.success(context, l10n.startSendFileToast);
    final compose = ref.read(sendComposeProvider.notifier);
    compose.clearFiles();
    compose.clearDevices();
    compose.closeOverlay();
    if (context.isCompactScreen) {
      final indexNotifier = ref.read(homePageIndexProvider.notifier);
      indexNotifier.set(fileTransferPageIndex);
    } else {
      showTransferQueueDialog(context);
    }
  }
}
