import 'dart:async';
import 'dart:io';

import 'package:clipshare/core/constants/platform_constants.dart';
import 'package:clipshare/core/database/app_database_provider.dart';
import 'package:clipshare/core/database/extensions/history_extension.dart';
import 'package:clipshare/core/database/tables/history.dart';
import 'package:clipshare/core/extensions/context_extension.dart';
import 'package:clipshare/core/extensions/file_extension.dart';
import 'package:clipshare/core/platform/channels/android/android_channel_provider.dart';
import 'package:clipshare/core/services/device/local_device_info_provider.dart';
import 'package:clipshare/core/services/history/history_event.dart';
import 'package:clipshare/core/services/history/history_recorder_provider.dart';
import 'package:clipshare/core/services/permission/permission_helper.dart';
import 'package:clipshare/core/settings/app_paths/app_paths_provider.dart';
import 'package:clipshare/core/settings/app_paths/image_save_path.dart';
import 'package:clipshare/core/settings/sync/sync_settings_provider.dart';
import 'package:clipshare/features/history/utils/history_ocr_request.dart';
import 'package:clipshare/features/history/widgets/history_ocr_indicator.dart';
import 'package:clipshare/l10n/l10n.dart';
import 'package:clipshare/shared/extensions/context_extension.dart';
import 'package:clipshare/shared/extensions/number_extension.dart';
import 'package:clipshare/shared/models/keyboard_shortcut.dart';
import 'package:clipshare/shared/utils/dialog.dart';
import 'package:clipshare/shared/utils/log.dart';
import 'package:clipshare/shared/utils/toast.dart';
import 'package:clipshare/shared/widgets/base/custom_keyboard_listener.dart';
import 'package:clipshare/shared/widgets/loading/loading.dart';
import 'package:clipshare_clipboard_listener/clipboard_manager.dart';
import 'package:clipshare_clipboard_listener/enums.dart';
import 'package:clipshare_ui/clipshare_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_image_gallery_saver/flutter_image_gallery_saver.dart';
import 'package:flutter_material_design_icons/flutter_material_design_icons.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:hotkey_manager/hotkey_manager.dart';
import 'package:material_ui/material_ui.dart';
import 'package:open_file_plus/open_file_plus.dart';
import 'package:ppocr_onnx/ppocr_onnx.dart';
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

  /// 非单位缩放时把单指拖动保留给图片平移。
  bool get isImageZoomed => _controller.value.getMaxScaleOnAxis() > 1.0;

  int _current = 1;
  int _total = 1;
  bool _initFinished = false;
  bool _showInfo = true;

  History get _currentImage => _images.isEmpty ? widget.history : _images[_current - 1];

  PageController? _pageController;
  final List<History> _images = [];

  /// 当前图片的文字布局，为空表示该图暂不支持选字。
  ///
  /// 布局随识别结果变化：预览页打开时读库，识别完成后经事件流刷新。
  List<OcrLine> _ocrLines = const <OcrLine>[];

  /// 布局内容与所属记录共同构成版本，同行数的坐标或文字替换仍需刷新。
  int? _ocrLayoutHistoryId;
  String? _ocrLayoutData;

  /// 当前选中的文字，供右键菜单与 Ctrl/Cmd+C 使用。
  OcrTextSelection? _textSelection;

  /// 布局版本变化时替换 key，使旧组件与宿主选区在同一帧丢弃。
  GlobalKey<OcrOverlayViewerState> _overlayKey = GlobalKey();

  /// 单指或鼠标实际占用选字手势时，暂停图片平移与翻页。
  bool _selectionDragging = false;

  /// 查询期间收到的增量优先于查询快照，避免识别或同步结果被旧行覆盖。
  final Map<int, History> _initialHistoryUpdates = {};
  bool _loadingImages = true;
  StreamSubscription<HistoryDeltaEvent>? _historySubscription;

  HistoryRecorderNotifier get _historyRecorder => ref.read(historyRecorderProvider.notifier);

  /// 触点计数：PageView 与 InteractiveViewer 共享手势，双指操作时
  /// 需禁用 PageView 翻页，让位给图片缩放。
  int _pointerCnt = 0;

  /// 是否已进入全黑预览态，首次布局时按预览页样式调整系统栏。
  bool _didSetDarkOverlay = false;

  /// 进入预览前的应用主题亮度，用于离开时恢复原系统栏样式。
  bool _wasDarkTheme = false;

  /// 先订阅记录增量，再启动查询，覆盖首帧前的识别与同步写回。
  @override
  void initState() {
    super.initState();
    _controller.addListener(_onImageTransformChanged);
    _historySubscription = _historyRecorder.events.listen(_onHistoryDelta);
    if (widget.single) {
      _images.add(widget.history);
      _current = 1;
      _total = 1;
      _initFinished = true;
      _pageController = PageController(initialPage: 0);
      _applyOcrLayout(widget.history);
      unawaited(_loadSingleImage());
    } else {
      unawaited(_loadAllImages());
    }
  }

  /// 缓存任意已加载图片的增量；仅当前图片立即应用文字布局。
  void _onHistoryDelta(HistoryDeltaEvent event) {
    if (!mounted || event.isDelete) {
      return;
    }
    final history = event.history;
    if (_loadingImages) {
      _initialHistoryUpdates[history.id] = history;
    }
    final index = _images.indexWhere((item) => item.id == history.id);
    if (index < 0) {
      return;
    }
    setState(() => _images[index] = history);
    _applyOcrLayout(history);
  }

  /// 单张预览也读取最新行，路由参数不作为识别结果的永久快照。
  Future<void> _loadSingleImage() async {
    final db = await ref.read(appDbProvider.future);
    final queried = await db.historyDao.getById(widget.history.id);
    if (!mounted) {
      return;
    }
    final history = _initialHistoryUpdates[widget.history.id] ?? queried ?? _images.first;
    _initialHistoryUpdates.clear();
    _loadingImages = false;
    setState(() => _images[0] = history);
    _applyOcrLayout(history);
  }

  /// 变换矩阵同时影响翻页权限。
  void _onImageTransformChanged() {
    if (mounted) {
      setState(() {});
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
    _images.addAll(images.map((history) => _initialHistoryUpdates[history.id] ?? history));
    if (_images.isEmpty) {
      _images.add(_initialHistoryUpdates[widget.history.id] ?? widget.history);
    }
    _initialHistoryUpdates.clear();
    _loadingImages = false;
    _total = _images.length;
    final i = _images.indexWhere((item) => item.id == widget.history.id);
    final index = i < 0 ? 0 : i;
    _current = index + 1;
    _pageController = PageController(initialPage: index);
    _initFinished = true;
    setState(() {});
    _applyOcrLayout(_currentImage);
  }

  /// 按记录 id 与完整布局内容应用当前图，连同宿主和文字层的旧选区一起清空。
  void _applyOcrLayout(History history) {
    if (history.id != _currentImage.id) {
      return;
    }
    final data = history.ocrData;
    if (_ocrLayoutHistoryId == history.id && _ocrLayoutData == data) {
      return;
    }
    final lines = history.ocrLayout.toOcrLines();
    setState(() {
      _resetSelectionState();
      _ocrLayoutHistoryId = history.id;
      _ocrLayoutData = data;
      _ocrLines = lines;
    });
  }

  /// 丢弃宿主选区与文字层状态；替换 key 不会在父组件构建中调用子组件 setState。
  void _resetSelectionState() {
    _overlayKey = GlobalKey();
    _textSelection = null;
    _selectionDragging = false;
  }

  bool get _canPre => _current > 1;

  bool get _canNext => _current < _total;

  /// 按相邻页偏移导航，页码与文字布局统一由 PageView 的切页通知更新。
  void _loadAdjacentImage(int direction) {
    final target = _current - 1 + direction;
    if (target < 0 || target >= _total) {
      return;
    }
    _pageController?.animateToPage(target, duration: 200.ms, curve: Curves.ease);
  }

  /// 渲染单张图片：当前页有文字布局时叠上选字层，否则只显示图片。
  ///
  /// 布局只属于当前记录，非当前页一律按普通图片渲染：PageView 会保留邻页，
  /// 若把当前图的坐标发给邻页，翻页过程中就会看到错位的高亮。
  /// 缩放平移由外层 [InteractiveViewer] 统一施加，保证文字层与图片始终对齐。
  Widget renderImageItem(int idx, BoxConstraints ct) {
    final history = _images[idx];
    final file = File(history.content);
    if (!file.existsSync()) {
      return CEmpty(text: l10n.previewPageNoSuchFile);
    }
    final image = FileImage(file);
    final isCurrent = idx == _current - 1 && history.id == _ocrLayoutHistoryId;
    if (!isCurrent || _ocrLines.isEmpty) {
      return Image(
        image: image,
        width: ct.maxWidth,
        height: ct.maxHeight,
      );
    }
    return OcrOverlayViewer(
      key: _overlayKey,
      image: image,
      lines: _ocrLines,
      selectionEnabled: true,
      // 预览图只用选区高亮表示可复制文字，悬浮不叠色。
      showHoverHighlight: false,
      onSelected: (line) {
        if (line == null) {
          _toggleInfo();
        }
      },
      onSelectionDragChanged: (active) {
        // recognizer 保持注册，仅改变宿主的手势权限；多指取消后仍可缩放。
        if (mounted && active != _selectionDragging) {
          setState(() => _selectionDragging = active);
        }
      },
      onSelectionChanged: (selection) {
        if (selection == _textSelection) {
          return;
        }
        setState(() => _textSelection = selection);
      },
      // 文字层内右键由行回调接管；没有选区时改弹页面自身的图片菜单。
      onLineSecondaryTap: (line, position) => _showLineMenu(history, position),
    );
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
            // 小屏下仅保留返回按钮，避免顶栏拥挤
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
      body: CustomKeyboardListener(
        shortcuts: [
          KeyboardShortcut(
            physicalKeys: {PhysicalKeyboardKey.escape},
            onTrigger: context.pop,
          ),
          KeyboardShortcut(
            modifierKeys: {isMacOS ? HotKeyModifier.meta : HotKeyModifier.control},
            physicalKeys: {PhysicalKeyboardKey.keyC},
            onTrigger: _copySelectionByShortcut,
          ),
        ],
        child: Container(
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
                              onPointerUp: (_) => _updatePointerCount(-1),
                              onPointerCancel: (_) => _updatePointerCount(-1),
                              onPointerDown: (_) => _updatePointerCount(1),
                              child: PageView.builder(
                                itemCount: _images.length,
                                controller: _pageController,
                                physics: _pointerCnt >= 2 || isImageZoomed || _selectionDragging
                                    ? const NeverScrollableScrollPhysics()
                                    : null,
                                onPageChanged: (idx) {
                                  setState(() {
                                    _current = idx + 1;
                                    _resetSelectionState();
                                  });
                                  _applyOcrLayout(_currentImage);
                                },
                                itemBuilder: (ctx, idx) {
                                  final selectable = idx == _current - 1 && _ocrLines.isNotEmpty;
                                  return GestureDetector(
                                    child: InteractiveViewer(
                                      maxScale: 15.0,
                                      transformationController: _controller,
                                      // 只有实际拖选占用平移；悬停和空白拖动不影响图片手势。
                                      panEnabled: !(selectable && _selectionDragging),
                                      child: renderImageItem(idx, ct),
                                    ),
                                    // 开启选字后单击用于放置文字光标，改由选字层处理
                                    onTap: selectable ? null : _toggleInfo,
                                    onSecondaryTapDown: (details) {
                                      showMenu(_images[idx], details.globalPosition);
                                    },
                                    onLongPressStart: (details) {
                                      if (isDesktop || selectable) {
                                        return;
                                      }
                                      showMenu(_images[idx], details.globalPosition);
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
                                          ? () => _loadAdjacentImage(-1)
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
                                          ? () => _loadAdjacentImage(1)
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
      ),
    );
  }

  /// Ctrl/Cmd+C：有选区时复制选中文字，否则不拦截，交回系统默认行为。
  void _copySelectionByShortcut() {
    final selection = _textSelection;
    if (selection == null || selection.text.isEmpty) {
      return;
    }
    unawaited(_copySelection(selection));
  }

  /// 文字层内右键：有选区时只提供复制选中部分，否则回落到页面自身的图片菜单。
  ///
  /// 条目在弹出时绑定当时的选区，菜单存活期间选区变化不会改变复制内容。
  void _showLineMenu(History history, Offset position) {
    final selection = _textSelection;
    if (selection == null || selection.text.isEmpty) {
      showMenu(history, position);
      return;
    }
    CContextMenuPanel.show(
      context,
      globalPosition: position,
      barrierHitTestBehavior: HitTestBehavior.opaque,
      onSecondaryTapDown: (details) => _showLineMenu(history, details.globalPosition),
      entries: [
        CMenuEntry.item(
          label: l10n.copyContent,
          icon: const Icon(Icons.copy),
          onTap: () => _copySelection(selection),
        ),
      ],
    );
  }

  /// 复制发起时的文字；仅在文字层与选区身份均未改变时收起原选区。
  Future<void> _copySelection(OcrTextSelection selection) async {
    final overlayKey = _overlayKey;
    final copied = await clipboardManager.copy(ClipboardContentType.text, selection.text);
    if (!mounted) {
      return;
    }
    if (!copied) {
      toast.error(context, l10n.copyFailed);
      return;
    }
    toast.success(context, l10n.copySuccess);
    if (identical(overlayKey, _overlayKey) && identical(selection, _textSelection)) {
      overlayKey.currentState?.clearSelection();
    }
  }

  /// 已结束与已取消的触点都需归还计数，多指缩放序列不会遗留翻页锁。
  void _updatePointerCount(int delta) {
    final count = _pointerCnt + delta;
    setState(() => _pointerCnt = count < 0 ? 0 : count);
  }

  /// 普通图片单击与选字层空白单击共用信息栏切换入口。
  void _toggleInfo() {
    setState(() => _showInfo = !_showInfo);
  }

  /// 展示图片右键菜单。
  void showMenu(History history, Offset position) {
    final imgPath = history.content;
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
      onSecondaryTapDown: (details) => showMenu(history, details.globalPosition),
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
        if (history.isImage)
          CMenuEntry.item(
            label: history.hasOcrText ? l10n.ocrRecognizeAgain : l10n.ocrRecognize,
            icon: const Icon(MdiIcons.ocr),
            onTap: () => unawaited(requestHistoryOcr(context, ref, history)),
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

  /// 退出时停止增量与变换监听，异步查询通过 mounted 丢弃后续结果。
  @override
  void dispose() {
    unawaited(_historySubscription?.cancel());
    _controller.removeListener(_onImageTransformChanged);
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
