import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:clipshare/core/database/app_database.dart';
import 'package:clipshare/core/database/app_database_provider.dart';
import 'package:clipshare/core/services/history/history_event.dart';
import 'package:clipshare/core/services/history/history_recorder_provider.dart';
import 'package:clipshare/core/services/model_resource/enums/model_resource_id.dart';
import 'package:clipshare/core/services/model_resource/model_resource_provider.dart';
import 'package:clipshare/core/services/model_resource/models/model_resource_status.dart';
import 'package:clipshare/core/services/ocr/history_ocr_provider.dart';
import 'package:clipshare/core/services/ocr/models/ocr_layout.dart';
import 'package:clipshare/core/services/ocr/models/ocr_layout_char.dart';
import 'package:clipshare/core/services/ocr/models/ocr_layout_line.dart';
import 'package:clipshare/core/services/ocr/utils/ocr_layout_codec.dart';
import 'package:clipshare/core/settings/app_paths/app_paths.dart';
import 'package:clipshare/core/settings/app_paths/app_paths_provider.dart';
import 'package:clipshare/core/settings/sync/sync_settings.dart';
import 'package:clipshare/core/settings/sync/sync_settings_provider.dart';
import 'package:clipshare/features/history/pages/preview_page.dart';
import 'package:clipshare/l10n/gen/app_localizations_en.dart';
import 'package:clipshare/l10n/l10n.dart';
import 'package:clipshare/shared/enums/history_content_type.dart';
import 'package:clipshare/shared/models/history/op_method.dart';
import 'package:clipshare/shared/utils/toast.dart';
import 'package:clipshare_clipboard_listener/clipboard_manager.dart' show kChannelName, kCopy;
import 'package:clipshare_ui/clipshare_ui.dart';
import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter_material_design_icons/flutter_material_design_icons.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:ppocr_onnx/ppocr_onnx.dart';

const _stageSize = Size(800, 600);
const _imageWidth = 400;
const _imageHeight = 300;
const _settleTime = Duration(milliseconds: 400);

/// 可发送真实历史增量的记录器替身，并暴露订阅状态供退出清理断言。
class _PreviewRecorder extends HistoryRecorderNotifier {
  final controller = StreamController<HistoryDeltaEvent>.broadcast(sync: true);

  @override
  Future<void> build() async {}

  @override
  Stream<HistoryDeltaEvent> get events => controller.stream;

  /// [history] 是已落库的完整行，[fromSync] 保留事件来源语义。
  void emitUpdate(History history, {bool fromSync = false}) {
    controller.add(HistoryDeltaEvent(history: history, operation: OpMethod.update, fromSync: fromSync));
  }
}

/// 不运行真实模型，记录手动识别调用次数供预览页断言。
class _PreviewOcr extends HistoryOcrNotifier {
  static int manualCalls = 0;

  @override
  Set<int> build() => {};

  @override
  void recognizeManually(History history) {
    manualCalls++;
  }
}

/// 构造测试行的四角，坐标均使用原图像素。
List<List<double>> _quad(double left, double top, double width, double height) {
  return [[left, top], [left + width, top], [left + width, top + height], [left, top + height]];
}

/// 产生同为一行但文字与坐标可替换的布局，字符几何支持真实拖选。
String _layout(String text, {double left = 80, double top = 100}) {
  const charWidth = 30.0;
  const lineHeight = 30.0;
  return OcrLayoutCodec.encode(OcrLayout(
    width: _imageWidth,
    height: _imageHeight,
    lines: [
      OcrLayoutLine(
        text: text,
        quad: _quad(left, top, text.length * charWidth, lineHeight),
        chars: [
          for (var i = 0; i < text.length; i++)
            OcrLayoutChar(text: text[i], quad: _quad(left + i * charWidth, top, charWidth, lineHeight)),
        ],
      ),
    ],
  ));
}

/// 找到当前文字层；相邻 PageView 页面不持有当前布局。
OcrOverlayViewer _overlay(WidgetTester tester) => tester.widget<OcrOverlayViewer>(find.byType(OcrOverlayViewer));

/// 以当前可见 InteractiveViewer 的共享控制器观察真实变换。
TransformationController _transform(WidgetTester tester) {
  return tester.widget<InteractiveViewer>(find.byType(InteractiveViewer).first).transformationController!;
}

/// 原图坐标按当前文字层的 contain 布局换算，支持真实拖选后的窗口尺寸变化。
Offset _point(WidgetTester tester, double x, double y) {
  final box = tester.renderObject<RenderBox>(find.byType(OcrOverlayViewer));
  final imageSize = Size(_imageWidth.toDouble(), _imageHeight.toDouble());
  final fitted = applyBoxFit(BoxFit.contain, imageSize, box.size);
  final destination = Alignment.center.inscribe(fitted.destination, Offset.zero & box.size);
  final local = destination.topLeft + Offset(x, y) * (fitted.destination.width / _imageWidth);
  return box.localToGlobal(local);
}

/// 读取文字层当前选区，作为拖选与清除后的外部可观测结果。
OcrTextSelection? _selection(WidgetTester tester) {
  return tester.state<OcrOverlayViewerState>(find.byType(OcrOverlayViewer)).currentSelection;
}

/// 在文字行上右键并点击复制条目；[x] 为原图坐标，需落在文字行内。
///
/// 菜单退场弹跳约 480ms，遮罩在动画结束前仍会吞掉指针，返回时保证菜单已移除。
Future<void> _copyViaLineMenu(WidgetTester tester, {double x = 90}) async {
  await tester.tapAt(_point(tester, x, 115), kind: PointerDeviceKind.mouse, buttons: kSecondaryMouseButton);
  await tester.pump(_settleTime);
  await tester.tap(find.text(l10n.copyContent));
  await tester.pumpAndSettle();
}

/// 两次移动跨过拖动阈值；[left] 为文字起点，首个按下后的重建覆盖识别器时序。
Future<void> _selectText(WidgetTester tester, {PointerDeviceKind kind = PointerDeviceKind.touch, double left = 80}) async {
  final gesture = await tester.startGesture(_point(tester, left + 10, 115), kind: kind);
  await tester.pump();
  await gesture.moveTo(_point(tester, left + 45, 115));
  await tester.pump();
  await gesture.moveTo(_point(tester, left + 105, 115));
  await tester.pump();
  await gesture.up();
  await tester.pump(_settleTime);
  await tester.pump();
}

/// 信息栏的目标位置是单击次数的外部可观测结果，不依赖私有 State 字段。
double _headerTop(WidgetTester tester) {
  final headers = tester.widgetList<AnimatedPositioned>(find.byType(AnimatedPositioned));
  return headers.firstWhere((widget) => widget.top != null).top!;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late AppDatabase db;
  late Directory directory;
  late _PreviewRecorder recorder;
  late ProviderContainer container;
  late CToastController previewToast;
  ProviderContainer? activeContainer;

  setUp(() async {
    l10n = AppLocalizationsEn();
    db = AppDatabase(NativeDatabase.memory());
    directory = await Directory.systemTemp.createTemp('preview_page_test_');
    recorder = _PreviewRecorder();
    previewToast = CToastController();
    final pictureRecorder = ui.PictureRecorder();
    final canvas = Canvas(pictureRecorder);
    canvas.drawColor(Colors.white, BlendMode.src);
    final picture = pictureRecorder.endRecording();
    final image = await picture.toImage(_imageWidth, _imageHeight);
    final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
    await File('${directory.path}/image.png').writeAsBytes(bytes!.buffer.asUint8List());
    image.dispose();
    picture.dispose();
  });

  tearDown(() async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(const MethodChannel(kChannelName), null);
    previewToast.dispose();
    activeContainer?.dispose();
    activeContainer = null;
    await recorder.controller.close();
    await db.close();
    await directory.delete(recursive: true);
  });

  /// 写入真实图片记录，空布局用于模拟识别尚未完成。
  Future<History> addImage(int id, {String? data}) async {
    final history = History(
      id: id,
      uid: 0,
      time: '2026-12-30 10:00:00',
      content: '${directory.path}/image.png',
      type: HistoryContentType.image.value,
      devId: 'preview-device',
      top: false,
      sync: false,
      size: 1,
      ocrData: data,
    );
    await db.historyDao.add(history);
    return history;
  }

  /// 挂载真实预览页；[databaseGate] 可挂起初始化查询以制造增量竞态。
  Future<void> pumpPage(WidgetTester tester, History history, {bool single = true, Completer<AppDatabase>? databaseGate}) async {
    _PreviewOcr.manualCalls = 0;
    tester.view.physicalSize = _stageSize;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    container = ProviderContainer(overrides: [
      appDbProvider.overrideWith((ref) async => databaseGate == null ? db : await databaseGate.future),
      historyRecorderProvider.overrideWith(() => recorder),
      historyOcrProvider.overrideWith(_PreviewOcr.new),
      modelResourceStatusProvider(ModelResourceId.ppocr).overrideWith((ref) async => const ModelResourceStatus(
        resource: ModelResourceId.ppocr,
        dirPath: '',
        files: [ModelResourceFileStatus(name: 'model', exists: true, size: 1)],
      )),
      syncSettingsProvider.overrideWith((ref) async => const SyncSettings()),
      appPathsProvider.overrideWith((ref) async => AppPaths(
        rootStorePath: directory.path,
        imageStorePath: directory.path,
        databasePath: directory.path,
        androidPrivateDocumentPath: '',
        androidPrivatePicturesPath: '',
        documentsPath: directory.path,
        luaLibDirPath: directory.path,
        cachePath: directory.path,
        logsDirPath: directory.path,
        updateDownloadFileDirPath: directory.path,
      )),
    ]);
    activeContainer = container;
    await container.read(syncSettingsProvider.future);
    await container.read(appPathsProvider.future);
    // 文件解码需先在真实异步区完成，首帧的 FileImage 直接复用已缓存图像。
    await tester.runAsync(() async {
      final ready = Completer<void>();
      final stream = FileImage(File(history.content)).resolve(ImageConfiguration.empty);
      final listener = ImageStreamListener((_, _) => ready.complete(), onError: ready.completeError);
      stream.addListener(listener);
      await ready.future;
      stream.removeListener(listener);
    });
    await tester.pumpWidget(UncontrolledProviderScope(
      container: container,
      child: MaterialApp(
        theme: CTheme.light(material: const CMaterialConfig(useBlur: false)),
        home: ToastScope(controller: previewToast, child: PreviewPage(history: history, single: single)),
      ),
    ));
    await tester.pump();
    await tester.pump(_settleTime);
  }

  /// 让动画走完但不等待 OCR 指示器的常驻呼吸 ticker。
  Future<void> settle(WidgetTester tester) async {
    await tester.pump();
    await tester.pump(_settleTime);
    await tester.pump();
  }

  testWidgets('同行数文字坐标替换和清空同步清除宿主与overlay选区', (tester) async {
    final history = await addImage(1, data: _layout('ABCD'));
    await pumpPage(tester, history);
    await _selectText(tester);
    expect(_selection(tester)?.text, 'ABCD');
    final oldKey = _overlay(tester).key;

    final updated = history.copyWith(ocrData: Value(_layout('WXYZ', left: 120)));
    await db.historyDao.updateHistory(updated);
    recorder.emitUpdate(updated);
    await settle(tester);
    expect(_overlay(tester).lines.single.text, 'WXYZ');
    expect(_overlay(tester).lines.single.polygon.first.dx, 120);
    expect(_overlay(tester).key, isNot(oldKey));
    expect(_selection(tester), isNull);
    expect(tester.takeException(), isNull);
    await _selectText(tester, left: 120);
    expect(_selection(tester)?.text, 'WXYZ');

    final cleared = updated.copyWith(ocrData: const Value(null));
    await db.historyDao.updateHistory(cleared);
    recorder.emitUpdate(cleared, fromSync: true);
    await settle(tester);
    expect(find.byType(OcrOverlayViewer), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('离页识别完成与同步替换更新缓存，回到图片立即使用新布局', (tester) async {
    final first = await addImage(2);
    final second = await addImage(1, data: _layout('EFGH'));
    await pumpPage(tester, first, single: false);
    final page = tester.widget<PageView>(find.byType(PageView)).controller!;
    page.jumpToPage(1);
    await settle(tester);
    expect(_overlay(tester).lines.single.text, 'EFGH');

    final completed = first.copyWith(ocrData: Value(_layout('IJKL', left: 110)));
    await db.historyDao.updateHistory(completed);
    recorder.emitUpdate(completed);
    await settle(tester);
    expect(_overlay(tester).lines.single.text, 'EFGH');
    page.jumpToPage(0);
    await settle(tester);
    expect(_overlay(tester).lines.single.text, 'IJKL');

    final synced = second.copyWith(ocrData: Value(_layout('MNOP', top: 140)));
    await db.historyDao.updateHistory(synced);
    recorder.emitUpdate(synced, fromSync: true);
    await settle(tester);
    expect(_overlay(tester).lines.single.text, 'IJKL');
    page.jumpToPage(1);
    await settle(tester);
    expect(_overlay(tester).lines.single.text, 'MNOP');
    expect(_overlay(tester).lines.single.polygon.first.dy, 140);
    await tester.pumpWidget(const SizedBox());
    expect(recorder.controller.hasListener, isFalse);
    recorder.emitUpdate(synced);
    await tester.pump();
    expect(tester.takeException(), isNull);
  });

  for (final single in [true, false]) {
    testWidgets('初始化查询期间增量优先于旧数据库快照 single=$single', (tester) async {
      final old = await addImage(1, data: _layout('ABCD'));
      final gate = Completer<AppDatabase>();
      await pumpPage(tester, old, single: single, databaseGate: gate);
      final newest = old.copyWith(ocrData: Value(_layout('WXYZ')));
      recorder.emitUpdate(newest, fromSync: true);
      gate.complete(db);
      await settle(tester);
      expect(_overlay(tester).lines.single.text, 'WXYZ');
      expect(tester.takeException(), isNull);
    });
  }

  for (final kind in [PointerDeviceKind.touch, PointerDeviceKind.mouse]) {
    testWidgets('实际$kind拖选不平移不翻页，空白单击仅切换一次信息栏', (tester) async {
      final first = await addImage(2, data: _layout('ABCD'));
      await addImage(1, data: _layout('EFGH'));
      await pumpPage(tester, first, single: false);
      final controller = _transform(tester);
      final before = controller.value.clone();
      await _selectText(tester, kind: kind);
      expect(_selection(tester)?.text, 'ABCD');
      expect(controller.value, before);
      expect(tester.widget<PageView>(find.byType(PageView)).controller!.page, 0);
      expect(_headerTop(tester), 0);

      await tester.tapAt(_point(tester, 330, 230));
      await settle(tester);
      expect(_selection(tester), isNull);
      expect(_headerTop(tester), -48);
      await tester.tapAt(_point(tester, 330, 230));
      await settle(tester);
      expect(_headerTop(tester), 0);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('第二触点取消选字后双指缩放，取消触点后恢复平移与翻页', (tester) async {
    final first = await addImage(2, data: _layout('ABCD'));
    await addImage(1, data: _layout('EFGH'));
    await pumpPage(tester, first, single: false);
    final one = await tester.startGesture(_point(tester, 90, 115), pointer: 1);
    await tester.pump();
    expect(tester.widget<InteractiveViewer>(find.byType(InteractiveViewer).first).panEnabled, isFalse);
    final two = await tester.startGesture(_point(tester, 200, 180), pointer: 2);
    await tester.pump();
    expect(tester.widget<InteractiveViewer>(find.byType(InteractiveViewer).first).panEnabled, isTrue);
    await one.moveTo(_point(tester, 60, 90));
    await two.moveTo(_point(tester, 260, 220));
    await tester.pump();
    await one.moveTo(_point(tester, 40, 70));
    await two.moveTo(_point(tester, 300, 240));
    await tester.pump();
    expect(_transform(tester).value.getMaxScaleOnAxis(), greaterThan(1));
    await one.cancel();
    await two.cancel();
    await settle(tester);
    expect(_selection(tester), isNull);
    expect(tester.widget<PageView>(find.byType(PageView)).physics, isA<NeverScrollableScrollPhysics>());

    _transform(tester).value = Matrix4.identity();
    await settle(tester);
    expect(tester.widget<PageView>(find.byType(PageView)).physics, isNull);
    await tester.dragFrom(const Offset(650, 440), const Offset(-580, 0));
    await settle(tester);
    await tester.pump(const Duration(seconds: 1));
    expect(tester.widget<PageView>(find.byType(PageView)).controller!.page, 1);
    expect(tester.takeException(), isNull);
  });

  testWidgets('单张路由快照过期时读取最新库行，空白点击保留普通图片行为', (tester) async {
    final history = await addImage(1);
    final latest = history.copyWith(ocrData: Value(_layout('ABCD')));
    await db.historyDao.updateHistory(latest);
    await pumpPage(tester, history);
    expect(_overlay(tester).lines.single.text, 'ABCD');

    final cleared = latest.copyWith(ocrData: const Value(null));
    await db.historyDao.updateHistory(cleared);
    recorder.emitUpdate(cleared, fromSync: true);
    await settle(tester);
    expect(find.byType(OcrOverlayViewer), findsNothing);
    await tester.tapAt(const Offset(650, 440));
    await settle(tester);
    expect(_headerTop(tester), -48);
    await tester.tapAt(const Offset(650, 440));
    await settle(tester);
    expect(_headerTop(tester), 0);
    expect(tester.takeException(), isNull);
  });

  testWidgets('文字拖选PointerCancel不提交并释放手势，随后仍可重新拖选', (tester) async {
    final history = await addImage(1, data: _layout('ABCD'));
    await pumpPage(tester, history);
    final gesture = await tester.startGesture(_point(tester, 90, 115));
    await tester.pump();
    await gesture.moveTo(_point(tester, 160, 115));
    await tester.pump();
    await gesture.cancel();
    await settle(tester);
    expect(_selection(tester), isNull);
    expect(tester.widget<InteractiveViewer>(find.byType(InteractiveViewer)).panEnabled, isTrue);
    expect(tester.widget<PageView>(find.byType(PageView)).physics, isNull);
    await _selectText(tester);
    expect(_selection(tester)?.text, 'ABCD');
    expect(tester.takeException(), isNull);
  });

  testWidgets('打开预览不自动识别，顶栏无识别按钮，右键菜单手动触发识别', (tester) async {
    final history = await addImage(1);
    await pumpPage(tester, history);
    expect(_PreviewOcr.manualCalls, 0);
    expect(find.byIcon(MdiIcons.ocr), findsNothing);

    await tester.tapAt(const Offset(400, 300), kind: PointerDeviceKind.mouse, buttons: kSecondaryMouseButton);
    await settle(tester);
    expect(find.text(l10n.ocrRecognize), findsOneWidget);
    await tester.tap(find.text(l10n.ocrRecognize));
    await tester.pump();
    await tester.pump();
    expect(_PreviewOcr.manualCalls, 1);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('文字层内无选区右键弹页面菜单，有选区右键只给复制', (tester) async {
    final history = await addImage(1, data: _layout('ABCD'));
    await pumpPage(tester, history);
    await tester.tapAt(_point(tester, 90, 115), kind: PointerDeviceKind.mouse, buttons: kSecondaryMouseButton);
    await settle(tester);
    expect(find.byType(CContextMenuPanel), findsOneWidget);
    final menu = tester.widget<CContextMenuPanel>(find.byType(CContextMenuPanel));
    final labels = menu.entries.map((entry) => entry.label).toList();
    expect(labels, containsAll([l10n.copyPath, l10n.openFilePos]));
    expect(labels, isNot(contains(l10n.copyContent)));
    await tester.tapAt(const Offset(700, 500));
    await settle(tester);
    expect(find.byType(CContextMenuPanel), findsNothing);
    expect(_headerTop(tester), 0);

    // 建立选区后同位置右键只给复制，且复制内容是选中部分而非整行。
    await _selectText(tester);
    await tester.tapAt(_point(tester, 90, 115), kind: PointerDeviceKind.mouse, buttons: kSecondaryMouseButton);
    await settle(tester);
    final lineMenu = tester.widget<CContextMenuPanel>(find.byType(CContextMenuPanel));
    expect(lineMenu.entries.map((entry) => entry.label), [l10n.copyContent]);
    await tester.tapAt(const Offset(700, 500));
    await settle(tester);
    expect(tester.takeException(), isNull);
  });

  testWidgets('未识别图片双击放大后禁用翻页，缩放复位后恢复翻页权限', (tester) async {
    final history = await addImage(1);
    await pumpPage(tester, history);
    const position = Offset(650, 440);
    await tester.tapAt(position);
    await tester.pump(const Duration(milliseconds: 50));
    await tester.tapAt(position);
    await settle(tester);
    expect(_transform(tester).value.getMaxScaleOnAxis(), 2.5);
    expect(tester.widget<PageView>(find.byType(PageView)).physics, isA<NeverScrollableScrollPhysics>());
    await tester.tapAt(position);
    await tester.pump(const Duration(milliseconds: 50));
    await tester.tapAt(position);
    await settle(tester);
    expect(_transform(tester).value, Matrix4.identity());
    expect(tester.widget<PageView>(find.byType(PageView)).physics, isNull);
    expect(tester.takeException(), isNull);
  });

  for (final replacement in ['同图重新拖选', '切换图片', '替换布局']) {
    testWidgets('异步复制期间$replacement后旧完成回调保留新选区', (tester) async {
      final history = await addImage(2, data: _layout('ABCD'));
      await addImage(1, data: _layout('EFGH'));
      await pumpPage(tester, history, single: false);
      final clipboardResult = Completer<bool>();
      final copiedTexts = <String>[];
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
        const MethodChannel(kChannelName),
        (call) async {
          if (call.method != kCopy) {
            return null;
          }
          final args = (call.arguments as Map).cast<String, dynamic>();
          copiedTexts.add(args['content'] as String);
          return clipboardResult.future;
        },
      );
      addTearDown(() {
        if (!clipboardResult.isCompleted) {
          clipboardResult.complete(false);
        }
      });
      await _selectText(tester);
      final sourceKey = _overlay(tester).key;
      await _copyViaLineMenu(tester);
      expect(copiedTexts, ['ABCD']);
      expect(clipboardResult.isCompleted, isFalse);

      if (replacement == '切换图片') {
        tester.widget<PageView>(find.byType(PageView)).controller!.jumpToPage(1);
        await settle(tester);
        expect(_overlay(tester).key, isNot(sourceKey));
      } else if (replacement == '替换布局') {
        final updated = history.copyWith(ocrData: Value(_layout('WXYZ', left: 120)));
        await db.historyDao.updateHistory(updated);
        recorder.emitUpdate(updated);
        await settle(tester);
        expect(_overlay(tester).key, isNot(sourceKey));
      }
      await _selectText(tester, left: replacement == '替换布局' ? 120 : 80);
      final replacementKey = _overlay(tester).key;
      expect(_selection(tester), isNotNull);
      clipboardResult.complete(true);
      await settle(tester);
      expect(_overlay(tester).key, replacementKey);
      expect(_selection(tester), isNotNull);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('异步复制未更换选区时仍清除原选区', (tester) async {
    final history = await addImage(1, data: _layout('ABCD'));
    await pumpPage(tester, history);
    final clipboardResult = Completer<bool>();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
      const MethodChannel(kChannelName),
      (call) async => call.method == kCopy ? await clipboardResult.future : null,
    );
    addTearDown(() {
      if (!clipboardResult.isCompleted) {
        clipboardResult.complete(false);
      }
    });
    await _selectText(tester);
    await _copyViaLineMenu(tester);
    expect(_selection(tester), isNotNull);
    clipboardResult.complete(true);
    await settle(tester);
    expect(_selection(tester), isNull);
    expect(tester.takeException(), isNull);
  });
}
