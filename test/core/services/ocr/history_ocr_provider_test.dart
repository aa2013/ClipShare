import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:clipshare/core/database/app_database.dart';
import 'package:clipshare/core/database/app_database_provider.dart';
import 'package:clipshare/core/database/extensions/history_extension.dart';
import 'package:clipshare/core/database/tables/history.dart';
import 'package:clipshare/core/runtime/snowflake/id_provider.dart';
import 'package:clipshare/core/services/device/local_device_info_provider.dart';
import 'package:clipshare/core/services/history/history_event.dart';
import 'package:clipshare/core/services/history/history_recorder_provider.dart';
import 'package:clipshare/core/services/model_resource/enums/model_resource_id.dart';
import 'package:clipshare/core/services/model_resource/models/model_resource_status.dart';
import 'package:clipshare/core/services/model_resource/model_resource_provider.dart';
import 'package:clipshare/core/services/model_resource/model_resource_service.dart';
import 'package:clipshare/core/services/ocr/history_ocr_provider.dart';
import 'package:clipshare/core/services/ocr/ocr_provider.dart';
import 'package:clipshare/core/services/ocr/ocr_service.dart';
import 'package:clipshare/core/services/transport/message_sync/sync_push_provider.dart';
import 'package:clipshare/core/settings/clipboard/clipboard_settings.dart';
import 'package:clipshare/core/settings/clipboard/clipboard_settings_provider.dart';
import 'package:clipshare/shared/enums/history_content_type.dart';
import 'package:clipshare/shared/models/history/module.dart';
import 'package:clipshare/shared/utils/snowflake.dart';
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ppocr_onnx/ppocr_onnx.dart';

import '../../../helpers/history_notifier_fakes.dart';

/// 固定返回指定文本的识别服务替身；[error] 非空时抛出该异常。
class _FakeOcrService extends OcrService {
  _FakeOcrService(this.text, {this.error})
    : super(resourceService: ModelResourceService(loadRootPath: () async => ''));

  final String text;
  final Object? error;
  final recognized = <int>[];

  /// 非空时识别挂起直到外部放行，用于断言进行中状态。
  Completer<void>? gate;

  @override
  Future<OcrResult> recognize(Uint8List imageBytes, {OcrMode mode = OcrMode.fast}) async {
    recognized.add(imageBytes.length);
    await gate?.future;
    final err = error;
    if (err != null) {
      throw err;
    }
    if (text.isEmpty) {
      return const OcrResult(lines: <OcrLine>[], detectMillis: 0, recognizeMillis: 0);
    }
    return OcrResult(
      // 带诊断信息与字符框，才能覆盖文字布局的写回路径
      lines: <OcrLine>[
        OcrLine(
          text: text,
          confidence: 1,
          polygon: const <Offset>[
            Offset(0, 0),
            Offset(100, 0),
            Offset(100, 20),
            Offset(0, 20),
          ],
          chars: <OcrChar>[
            OcrChar(
              text: text,
              confidence: 1,
              polygon: const <Offset>[
                Offset(0, 0),
                Offset(100, 0),
                Offset(100, 20),
                Offset(0, 20),
              ],
            ),
          ],
        ),
      ],
      detectMillis: 0,
      recognizeMillis: 0,
      diagnostics: OcrDiagnostics(
        accurate: false,
        width: 200,
        height: 300,
        branchCount: 1,
        regionCount: 1,
        lineCount: 1,
        detection: _emptyTiming(),
        recognition: _emptyTiming(),
      ),
    );
  }
}

/// 空耗时快照，识别替身不产生真实计时。
OcrStageTiming _emptyTiming() {
  return OcrStageTiming(
    totalMicros: 0,
    steps: const <OcrStep, int>{},
    inferenceCount: 0,
    maxInferenceMicros: 0,
    outputElements: 0,
  );
}

class _FakeHistoryRecorder extends HistoryRecorderNotifier {
  final deltas = <HistoryDeltaEvent>[];

  @override
  Future<void> build() async {}

  @override
  void emitDelta(HistoryDeltaEvent event) {
    deltas.add(event);
  }
}

/// 构造模型资源检查结果，[installed] 决定必需文件是否存在。
ModelResourceStatus _status(bool installed) {
  return ModelResourceStatus(
    resource: ModelResourceId.ppocr,
    dirPath: '/tmp/ppocr',
    files: [
      for (final name in ModelResourceId.ppocr.requiredFiles)
        ModelResourceFileStatus(name: name, exists: installed, size: installed ? 1 : 0),
    ],
  );
}

void main() {
  late Directory tempDir;
  late AppDatabase db;
  late ProviderContainer container;
  late _FakeOcrService ocrService;
  late _FakeHistoryRecorder recorder;
  late FakeSyncPushNotifier syncPush;

  /// 组装容器；[autoOcr] 为自动识别开关，[installed] 为模型是否已安装。
  Future<void> buildContainer({
    required bool autoOcr,
    required bool installed,
    String text = '识别文本',
    Object? error,
  }) async {
    ocrService = _FakeOcrService(text, error: error);
    recorder = _FakeHistoryRecorder();
    syncPush = FakeSyncPushNotifier();
    container = ProviderContainer(
      overrides: [
        appDbProvider.overrideWith((ref) async => db),
        idProvider.overrideWith((ref) => Snowflake(1)),
        localDeviceInfoProvider.overrideWith((ref) async => fakeLocalDeviceInfo()),
        historyRecorderProvider.overrideWith(() => recorder),
        syncPushProvider.overrideWith(() => syncPush),
        ocrServiceProvider.overrideWith((ref) => ocrService),
        clipboardSettingsProvider.overrideWith((ref) async => ClipboardSettings(autoOcrImage: autoOcr)),
        modelResourceStatusProvider(ModelResourceId.ppocr).overrideWith((ref) async => _status(installed)),
      ],
    );
    addTearDown(container.dispose);
    await container.read(localDeviceInfoProvider.future);
  }

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('history_ocr_test');
    db = AppDatabase(NativeDatabase.memory());
  });

  tearDown(() async {
    await db.close();
    if (await tempDir.exists()) {
      await tempDir.delete(recursive: true);
    }
  });

  /// 写入一张真实存在的图片文件对应的历史记录。
  Future<History> addImage(int id, {String? ocrText}) async {
    final file = File('${tempDir.path}/$id.png');
    await file.writeAsBytes([1, 2, 3, 4]);
    final history = History(
      id: id,
      uid: 0,
      time: '2026-12-30 10:00:00',
      content: file.path,
      type: HistoryContentType.image.value,
      devId: 'guid',
      top: false,
      sync: false,
      size: 4,
      ocrText: ocrText,
    );
    await db.historyDao.add(history);
    return history;
  }

  /// 等待识别编排落地完成：结果写库或状态清空。
  Future<void> waitIdle() async {
    final notifier = container.read(historyOcrProvider.notifier);
    for (var i = 0; i < 100; i++) {
      await Future<void>.delayed(const Duration(milliseconds: 20));
      if (notifier.state.isEmpty) {
        // 串行链可能尚未开始，短暂等待后确认无进行中任务
        await Future<void>.delayed(const Duration(milliseconds: 40));
        if (notifier.state.isEmpty) {
          return;
        }
      }
    }
    fail('OCR 任务未在预期时间内结束');
  }

  test('采集后自动识别写入结果并登记同步记录', () async {
    await buildContainer(autoOcr: true, installed: true);
    final history = await addImage(1);

    container.read(historyOcrProvider.notifier).recognizeAfterCapture(history);
    await waitIdle();

    expect(ocrService.recognized, hasLength(1));
    final saved = await db.historyDao.getById(1);
    expect(saved?.ocrText, '识别文本');
    // 布局与文本同批写入，预览页才能按字符选字
    expect(saved?.ocrData, isNotNull);
    expect(saved!.ocrLayout.lines.single.text, '识别文本');
    expect(saved.ocrLayout.width, 200);
    expect(saved.ocrLayout.height, 300);
    expect(syncPush.pushed.single.module, Module.historyOcr);
    expect(recorder.deltas.single.isUpdate, isTrue);
  });

  test('开关关闭时不自动识别', () async {
    await buildContainer(autoOcr: false, installed: true);
    final history = await addImage(1);

    container.read(historyOcrProvider.notifier).recognizeAfterCapture(history);
    await waitIdle();

    expect(ocrService.recognized, isEmpty);
    expect((await db.historyDao.getById(1))?.ocrText, isNull);
  });

  test('模型未安装或不支持的类型不会发起识别', () async {
    await buildContainer(autoOcr: true, installed: false);
    final image = await addImage(1);
    final text = History(
      id: 2,
      uid: 0,
      time: '2026-12-30 10:00:00',
      content: 'hello',
      type: HistoryContentType.text.value,
      devId: 'guid',
      top: false,
      sync: false,
      size: 5,
    );
    await db.historyDao.add(text);

    final notifier = container.read(historyOcrProvider.notifier);
    notifier.recognizeAfterCapture(image);
    notifier.recognizeAfterCapture(text);
    await waitIdle();

    expect(ocrService.recognized, isEmpty);
    expect((await db.historyDao.getById(1))?.ocrText, isNull);
    expect(syncPush.pushed, isEmpty);
  });

  test('手动识别不受开关限制且可覆盖已有结果', () async {
    await buildContainer(autoOcr: false, installed: true, text: '新的结果');
    final history = await addImage(1, ocrText: '旧结果');

    container.read(historyOcrProvider.notifier).recognizeManually(history);
    await waitIdle();

    expect((await db.historyDao.getById(1))?.ocrText, '新的结果');
  });

  test('空识别结果不写库也不产生同步记录', () async {
    await buildContainer(autoOcr: true, installed: true, text: '   ');
    final history = await addImage(1);

    container.read(historyOcrProvider.notifier).recognizeManually(history);
    await waitIdle();

    expect((await db.historyDao.getById(1))?.ocrText, isNull);
    expect(syncPush.pushed, isEmpty);
    expect(recorder.deltas, isEmpty);
  });

  test('识别失败时清理进行中状态且不写库', () async {
    await buildContainer(autoOcr: true, installed: true, error: StateError('model missing'));
    final history = await addImage(1);

    final notifier = container.read(historyOcrProvider.notifier);
    notifier.recognizeManually(history);
    await waitIdle();

    expect(notifier.state, isEmpty);
    expect((await db.historyDao.getById(1))?.ocrText, isNull);
  });

  test('识别期间进行中状态包含该记录 id', () async {
    await buildContainer(autoOcr: true, installed: true);
    final history = await addImage(1);

    final notifier = container.read(historyOcrProvider.notifier);
    final gate = Completer<void>();
    ocrService.gate = gate;
    notifier.recognizeManually(history);
    // 识别挂起期间应处于进行中状态
    for (var i = 0; i < 100 && notifier.state.isEmpty; i++) {
      await Future<void>.delayed(const Duration(milliseconds: 10));
    }
    expect(notifier.isRecognizing(1), isTrue);
    gate.complete();
    await waitIdle();
    expect(notifier.isRecognizing(1), isFalse);
  });
}
