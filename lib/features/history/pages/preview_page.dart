import 'dart:async';
import 'dart:io';

import 'package:clipshare/core/constants/platform_constants.dart';
import 'package:clipshare/core/database/app_database_provider.dart';
import 'package:clipshare/core/database/tables/history.dart';
import 'package:clipshare/core/extensions/context_extension.dart';
import 'package:clipshare/core/extensions/file_extension.dart';
import 'package:clipshare/core/platform/channels/android/android_channel_provider.dart';
import 'package:clipshare/core/services/device/local_device_info_provider.dart';
import 'package:clipshare/core/services/permission/permission_helper.dart';
import 'package:clipshare/core/settings/app_paths/app_paths_provider.dart';
import 'package:clipshare/core/settings/app_paths/image_save_path.dart';
import 'package:clipshare/core/settings/sync/sync_settings_provider.dart';
import 'package:clipshare/features/history/utils/history_ocr_request.dart';
import 'package:clipshare/features/history/widgets/history_ocr_indicator.dart';
import 'package:clipshare/l10n/l10n.dart';
import 'package:clipshare/shared/extensions/context_extension.dart';
import 'package:clipshare/shared/extensions/number_extension.dart';
import 'package:clipshare/shared/utils/dialog.dart';
import 'package:clipshare/shared/utils/log.dart';
import 'package:clipshare/shared/utils/toast.dart';
import 'package:clipshare/shared/widgets/loading/loading.dart';
import 'package:clipshare_clipboard_listener/clipboard_manager.dart';
import 'package:clipshare_clipboard_listener/enums.dart';
import 'package:clipshare_ui/clipshare_ui.dart';
import 'package:flutter_image_gallery_saver/flutter_image_gallery_saver.dart';
import 'package:flutter_material_design_icons/flutter_material_design_icons.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:open_file_plus/open_file_plus.dart';
import 'package:share_plus/share_plus.dart';

/// 预览页路由参数，go_router 通过 extra 携带历史记录与展示配置。
class PreviewRouteArgs {
  final History history;
  final bool onlyView;
  final bool single;

  const PreviewRouteArgs({
    required this.history,
    this.onlyView = false,
    this.single = false,
  });
}

/// 图片历史全屏预览页，支持单张查看与全部图片滑动浏览。
class PreviewPage extends ConsumerStatefulWidget {
  final History history;

  /// 仅查看模式：不展示底部操作栏。
  final bool onlyView;

  /// 单张模式：只显示传入的这条记录，不再加载全部图片做滑动浏览。
  final bool single;

  const PreviewPage({
    super.key,
    required this.history,
    this.onlyView = false,
    this.single = false,
  });

  @override
  ConsumerState<PreviewPage> createState() => _PreviewPageState();
}

class _PreviewPageState extends ConsumerState<PreviewPage> {
  static const tag = 'PreviewPage';
  final TransformationController _controller = TransformationController();

  /// 是否处于放大状态，通过变换矩阵第二行是否仍等于单位矩阵判断。
  bool get isImageZoomed => _controller.value.getRow(2) != Matrix4.identity().getRow(2);

  int _current = 1;
  int _total = 1;
  bool _initFinished = false;
  bool _showInfo = true;

  History get _currentImage => _images.isEmpty ? widget.history : _images[_current - 1];

  PageController? _pageController;
  final List<History> _images = [];

  /// 触点计数：PageView 与 InteractiveViewer 共享手势，双指操作时
  /// 需禁用 PageView 翻页，让位给图片缩放。
  int _pointerCnt = 0;

  /// 是否已进入全黑预览态，首次布局时按预览页样式调整系统栏。
  bool _didSetDarkOverlay = false;

  /// 进入预览前的应用主题亮度，用于离开时恢复原系统栏样式。
  bool _wasDarkTheme = false;

  @override
  void initState() {
    super.initState();
    if (widget.single) {
      _images.add(widget.history);
      _current = 1;
      _total = 1;
      _initFinished = true;
      _pageController = PageController(initialPage: 0);
    } else {
      _loadAllImages();
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_didSetDarkOverlay) {
      return;
    }
    _didSetDarkOverlay = true;
    _wasDarkTheme = context.isDarkMode;
    // 全黑预览态下系统栏图标统一用浅色。
    unawaited(applySystemUIOverlayStyle(Brightness.dark));
  }

  /// 加载全部图片历史并定位到传入记录，实现左右滑动浏览。
  Future<void> _loadAllImages() async {
    final db = await ref.read(appDbProvider.future);
    final images = await db.historyDao.getAllImages();
    if (!mounted) {
      return;
    }
    _images.addAll(images);
    _total = _images.length;
    final i = images.indexWhere((item) => item.id == widget.history.id);
    final index = i < 0 ? 0 : i;
    _current = index + 1;
    _pageController = PageController(initialPage: index);
    _initFinished = true;
    setState(() {});
  }

  bool get _canPre => _current > 1;

  bool get _canNext => _current < _total;

  void _loadPreImage() {
    if (!_canPre) return;
    _current--;
    _pageController?.previousPage(
      duration: 200.ms,
      curve: Curves.ease,
    );
    setState(() {});
  }

  void _loadNextImage() {
    if (!_canNext) return;
    _current++;
    _pageController?.nextPage(
      duration: 200.ms,
      curve: Curves.ease,
    );
    setState(() {});
  }

  Widget renderImageItem(int idx, BoxConstraints ct) {
    final file = File(_images[idx].content);
    if (file.existsSync()) {
      return Image.file(
        file,
        width: ct.maxWidth,
        height: ct.maxHeight,
      );
    }
    return CEmpty(text: l10n.previewPageNoSuchFile);
  }

  @override
  Widget build(BuildContext context) {
    const height = 48.0;
    final isCompactScreen = context.isCompactScreen;
    final header = SizedBox(
      height: height,
      child: Container(
        color: Colors.black.withValues(alpha: 0.5),
        child: Row(
          children: [
            const SizedBox(width: 15),
            CIconButton(
              hoverColor: Colors.white12,
              onPressed: () => context.pop(),
              icon: const Icon(Icons.arrow_back_outlined, color: Colors.white),
            ),
            const SizedBox(width: 15),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: GestureDetector(
                      onDoubleTap: () {
                        // 双击复制当前图片路径文本
                        clipboardManager.copy(
                          ClipboardContentType.text,
                          _currentImage.content,
                        );
                        toast.success(
                          context,
                          l10n.copyPathSuccess,
                        );
                      },
                      child: Text(
                        _currentImage.content,
                        style: const TextStyle(
                          fontSize: 18,
                          height: CTextTheme.lhTight,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                  Text(
                    _currentImage.time,
                    style: const TextStyle(
                      fontSize: 15,
                      height: CTextTheme.lhTight,
                      color: Colors.white70,
                    ),
                  ),
                ],
              ),
            ),
            HistoryOcrIndicator(
              historyId: _currentImage.id,
              size: 18,
            ),
            const SizedBox(width: 5),
            CIconButton(
              hoverColor: Colors.white12,
              onPressed: () => unawaited(requestHistoryOcr(context, ref, _currentImage)),
              icon: const Icon(MdiIcons.ocr, color: Colors.white),
            ),
            const SizedBox(width: 5),
            // 小屏下仅保留返回按钮，避免顶栏拥挤
            if (!isCompactScreen) const SizedBox(width: 5),
            if (!isCompactScreen)
              CIconButton(
                hoverColor: Colors.white12,
                onPressed: () => context.pop(),
                icon: const Icon(Icons.close, color: Colors.white),
              ),
            const SizedBox(width: 5),
          ],
        ),
      ),
    );
    final footer = SizedBox(
      height: height,
      child: Container(
        color: Colors.black.withValues(alpha: 0.5),
        child: Row(
          children: [
            Expanded(
              child: Center(
                child: Visibility(
                  visible: _total > 0,
                  child: Text(
                    '$_current/$_total',
                    style: const TextStyle(color: Colors.white),
                  ),
                ),
              ),
            ),
            if (isMobile)
              CIconButton(
                size: .sm,
                onPressed: () {
                  Share.shareXFiles(
                    [XFile(_currentImage.content)],
                    text: l10n.shareFile,
                  );
                },
                hoverColor: Colors.white12,
                icon: const Icon(Icons.share, color: Colors.white, size: 15),
              ),
            const SizedBox(width: 15),
          ],
        ),
      ),
    );
    // 无顶栏：黑色内容铺满全屏，SafeArea 保持图片在状态栏下方。
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: Container(
        color: Colors.black,
        child: SafeArea(
          child: LayoutBuilder(
            builder: (ctx, ct) {
              return SizedBox(
                width: ct.maxWidth,
                height: ct.maxHeight,
                child: _initFinished
                    ? Stack(
                        children: [
                          GestureDetector(
                            // 右击空白区域关闭预览
                            onSecondaryTap: () => context.pop(),
                            // 双击空白区域放大或复位
                            onDoubleTap: () => _toggleZoom(
                              Offset(ct.maxWidth / 2, ct.maxHeight / 2),
                            ),
                            // Listener 解决 PageView 与 InteractiveViewer 之间的缩放与滚动冲突
                            child: Listener(
                              onPointerUp: (_) => setState(() => _pointerCnt--),
                              onPointerDown: (_) {
                                _pointerCnt++;
                                setState(() {});
                              },
                              child: PageView.builder(
                                itemCount: _images.length,
                                controller: _pageController,
                                physics: _pointerCnt == 2 || isImageZoomed
                                    ? const NeverScrollableScrollPhysics()
                                    : null,
                                onPageChanged: (idx) {
                                  _current = idx + 1;
                                  setState(() {});
                                },
                                itemBuilder: (ctx, idx) {
                                  return GestureDetector(
                                    child: InteractiveViewer(
                                      maxScale: 15.0,
                                      transformationController: _controller,
                                      child: renderImageItem(idx, ct),
                                    ),
                                    onTap: () {
                                      setState(() => _showInfo = !_showInfo);
                                    },
                                    onSecondaryTapDown: (details) {
                                      final imgPath = _images[idx].content;
                                      showMenu(imgPath, details.globalPosition);
                                    },
                                    onLongPressStart: (details) {
                                      if (isDesktop) {
                                        return;
                                      }
                                      final imgPath = _images[idx].content;
                                      showMenu(imgPath, details.globalPosition);
                                    },
                                  );
                                },
                              ),
                            ),
                          ),
                          AnimatedPositioned(
                            duration: 150.ms,
                            top: _showInfo ? 0 : -height,
                            left: 0,
                            right: 0,
                            child: header,
                          ),
                          Visibility(
                            visible: _showInfo &&
                                _canPre &&
                                !context.isCompactScreen,
                            child: Positioned(
                              left: 10,
                              top: 0,
                              bottom: 0,
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Container(
                                    height: 48,
                                    width: 48,
                                    decoration: BoxDecoration(
                                      borderRadius: BorderRadius.circular(50),
                                      color: Colors.black.withValues(
                                        alpha: 0.4,
                                      ),
                                    ),
                                    child: CIconButton(
                                      hoverColor: Colors.white12,
                                      icon: const Icon(
                                        Icons.chevron_left,
                                        color: Colors.white,
                                        size: 30,
                                      ),
                                      onPressed: _canPre
                                          ? _loadPreImage
                                          : null,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          Visibility(
                            visible: _showInfo &&
                                _canNext &&
                                !context.isCompactScreen,
                            child: Positioned(
                              right: 10,
                              top: 0,
                              bottom: 0,
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Container(
                                    height: 48,
                                    width: 48,
                                    decoration: BoxDecoration(
                                      borderRadius: BorderRadius.circular(50),
                                      color: Colors.black.withValues(
                                        alpha: 0.4,
                                      ),
                                    ),
                                    child: CIconButton(
                                      hoverColor: Colors.white12,
                                      icon: const Icon(
                                        Icons.chevron_right,
                                        color: Colors.white,
                                        size: 30,
                                      ),
                                      onPressed: _canNext
                                          ? _loadNextImage
                                          : null,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          AnimatedPositioned(
                            duration: 150.ms,
                            bottom: _showInfo ? 0 : -height,
                            left: 0,
                            right: 0,
                            child: Visibility(
                              visible: !widget.onlyView,
                              child: footer,
                            ),
                          ),
                        ],
                      )
                    : const Loading(),
              );
            },
          ),
        ),
      ),
    );
  }

  /// 展示图片右键菜单。
  void showMenu(String imgPath, Offset position) {
    // 源图片在应用私有目录时，相册与文件管理器都看不到，才需要提供导出入口
    final isPrivateStoreImage = isAndroidPrivatePath(imgPath);
    final syncSettings = ref.read(syncSettingsProvider).requireValue;
    final appPaths = ref.read(appPathsProvider).requireValue;
    final save2Pictures = syncSettings.saveToPictures;
    final imageStorePath = appPaths.imageStorePath;
    CContextMenuPanel.show(
      context,
      globalPosition: position,
      // 整页持有双击放大识别器，遮罩需拦截下层，点击空白才能立即关闭。
      barrierHitTestBehavior: HitTestBehavior.opaque,
      // 遮罩拦截右键后，按新位置重开菜单。
      onSecondaryTapDown: (details) => showMenu(imgPath, details.globalPosition),
      entries: [
        if (isPrivateStoreImage || (isIOS && !save2Pictures))
          CMenuEntry.item(
            label: l10n.saveToLocal,
            icon: const Icon(Icons.save_alt),
            onTap: () async {
              if (Platform.isAndroid) {
                final rootStorePath = appPaths.rootStorePath;
                final localDeviceInfo = ref.read(localDeviceInfoProvider).requireValue;
                final osVersion = localDeviceInfo.androidOsVersion;
                //如果没有权限则请求
                if (!(await PermissionHelper.testAndroidStoragePerm(rootStorePath, osVersion))) {
                  await PermissionHelper.reqAndroidStoragePerm(rootStorePath, osVersion);
                }
                final originFile = File(imgPath);
                final fileName = originFile.fileName;
                final newPath = resolveManualImageSavePath(
                  imageStorePath: imageStorePath,
                  fileName: fileName,
                );
                try {
                  await File(newPath).parent.create(recursive: true);
                  // 先读入内存再写入，避免 File.copy 自复制时先删目标文件导致 0B
                  final bytes = await originFile.readAsBytes();
                  await File(newPath).writeAsBytes(bytes);
                  if (mounted) {
                    toast.success(
                      context,
                      l10n.saveSuccess,
                    );
                  }
                  final androidChannel = ref.read(androidChannelProvider.notifier);
                  androidChannel.notifyMediaScan(newPath);
                } catch (err, stack) {
                  logger.error(tag, '$err $stack');
                  if (!mounted) {
                    return;
                  }
                  toast.warn(context, l10n.saveFailed);
                }
              } else {
                if (await PermissionHelper.checkIOSPhotoPermission()) {
                  if (!await PermissionHelper.reqIOSPhotoPermission()) {
                    if(mounted) {
                      unawaited(dialogManager.tips(
                        context,
                        text: l10n.noPhotoPermission,
                      ));
                    }
                    return;
                  }
                  final file = File(imgPath);
                  final bytes = await file.readAsBytes();
                  final imageSaver = ImageGallerySaver();
                  await imageSaver.saveImage(bytes);
                  if (!mounted) {
                    return;
                  }
                  toast.success(context, l10n.saveSuccess);
                } else {
                  if(mounted) {
                    unawaited(dialogManager.tips(
                      context,
                      text: l10n.noPhotoPermission,
                    ));
                  }
                }
              }
            },
          ),
        if (isDesktop)
          CMenuEntry.item(
            label: l10n.openWithOtherApplications,
            icon: const Icon(Icons.open_in_new),
            onTap: () {
              OpenFile.open(imgPath);
            },
          ),
        CMenuEntry.item(
          label: l10n.openFilePos,
          icon: const Icon(Icons.folder_outlined),
          onTap: () async {
            final opened = await File(imgPath).openPath();
            if (!mounted) {
              return;
            }
            if (!opened) {
              toast.warn(context, l10n.openFailed);
            }
          },
        ),
        CMenuEntry.item(
          label: l10n.copyPath,
          icon: const Icon(Icons.copy),
          onTap: () async {
            final copied = await clipboardManager.copy(
              ClipboardContentType.text,
              imgPath,
            );
            if (!mounted) {
              return;
            }
            if (copied) {
              toast.success(context, l10n.copyPathSuccess);
            } else {
              toast.error(context, l10n.copyFailed);
            }
          },
        ),
        if (isDesktop)
          CMenuEntry.item(
            label: l10n.close,
            icon: const Icon(Icons.close),
            onTap: () {
              context.pop();
            },
          ),
      ],
    );
  }

  /// 以指定焦点放大 2.5 倍，再次调用复位。
  ///
  /// 平移系数取 -(放大倍数-1)，保证焦点处的画面内容不发生跳动。
  void _toggleZoom(Offset focalPoint) {
    if (isImageZoomed) {
      _controller.value = Matrix4.identity();
    } else {
      _controller.value = Matrix4.identity()
        ..translateByDouble(
          -1.5 * focalPoint.dx,
          -1.5 * focalPoint.dy,
          0.0,
          1.0,
        )
        ..scaleByDouble(2.5, 2.5, 1.0, 1.0);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    _pageController?.dispose();
    if (_didSetDarkOverlay) {
      // dispose 时已无法使用 context，按进入前记录的主题亮度还原系统栏样式
      WidgetsBinding.instance.addPostFrameCallback((_) {
        unawaited(applySystemUIOverlayStyle(_wasDarkTheme ? Brightness.dark : Brightness.light));
      });
    }
    super.dispose();
  }
}
