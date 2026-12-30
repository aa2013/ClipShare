import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:clipshare/core/database/app_database.dart';
import 'package:clipshare/core/database/app_database_provider.dart';
import 'package:clipshare/core/runtime/snowflake/id_provider.dart';
import 'package:clipshare/core/services/clipboard/clipboard_source_provider.dart';
import 'package:clipshare/core/services/device/local_device_info_provider.dart';
import 'package:clipshare/core/services/history/history_event.dart';
import 'package:clipshare/core/services/history/history_recorder_provider.dart';
import 'package:clipshare/core/services/model_resource/enums/model_resource_id.dart';
import 'package:clipshare/core/services/model_resource/models/model_resource_status.dart';
import 'package:clipshare/core/services/model_resource/model_resource_provider.dart';
import 'package:clipshare/core/services/model_resource/model_resource_service.dart';
import 'package:clipshare/core/services/ocr/ocr_provider.dart';
import 'package:clipshare/core/services/ocr/ocr_service.dart';
import 'package:clipshare/core/services/tag/tag_provider.dart';
import 'package:clipshare/core/services/transport/message_sync/sync_push_provider.dart';
import 'package:clipshare/core/settings/app_paths/app_paths.dart';
import 'package:clipshare/core/settings/app_paths/app_paths_provider.dart';
import 'package:clipshare/core/settings/clipboard/clipboard_settings.dart';
import 'package:clipshare/core/settings/clipboard/clipboard_settings_provider.dart';
import 'package:clipshare/shared/enums/history_content_type.dart';
import 'package:clipshare/shared/utils/snowflake.dart';
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ppocr_onnx/ppocr_onnx.dart';

import '../../../helpers/history_notifier_fakes.dart';

/// 固定返回文本的识别服务替身，记录调用次数。
class _FakeOcrService extends OcrService {
  _FakeOcrService()
    : super(resourceService: ModelResourceService(loadRootPath: () async => ''));

  int calls = 0;

  @override
  Future<OcrResult> recognize(Uint8List imageBytes, {OcrMode mode = OcrMode.fast}) async {
    calls++;
    return const OcrResult(
      lines: [OcrLine(text: '截图文字', confidence: 1, polygon: [])],
      detectMillis: 0,
      recognizeMillis: 0,
    );
  }
}

/// 已安装状态的模型检查结果。
ModelResourceStatus _installed() {
  return ModelResourceStatus(
    resource: ModelResourceId.ppocr,
    dirPath: '/tmp/ppocr',
    files: [
      for (final name in ModelResourceId.ppocr.requiredFiles)
        ModelResourceFileStatus(name: name, exists: true, size: 1),
    ],
  );
}

void main() {
  late Directory tempDir;
  late AppDatabase db;
  late ProviderContainer container;
  late _FakeOcrService ocrService;
  late FakeSyncPushNotifier syncPush;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('recorder_ocr_test');
    db = AppDatabase(NativeDatabase.memory());
  });

  tearDown(() async {
    container.dispose();
    await db.close();
    if (await tempDir.exists()) {
      await tempDir.delete(recursive: true);
    }
  });

  /// 组装采集流程依赖：开关开启、模型已安装、图片落盘目录指向临时目录。
  Future<void> prepare({bool autoOcr = true}) async {
    ocrService = _FakeOcrService();
    syncPush = FakeSyncPushNotifier();
    container = ProviderContainer(
      overrides: [
        appDbProvider.overrideWith((ref) async => db),
        appPathsProvider.overrideWith(
          (ref) async => AppPaths(
            rootStorePath: tempDir.path,
            imageStorePath: tempDir.path,
            databasePath: tempDir.path,
            androidPrivateDocumentPath: tempDir.path,
            androidPrivatePicturesPath: tempDir.path,
            documentsPath: tempDir.path,
            luaLibDirPath: tempDir.path,
            cachePath: tempDir.path,
            logsDirPath: tempDir.path,
            updateDownloadFileDirPath: tempDir.path,
          ),
        ),
        idProvider.overrideWith((ref) => Snowflake(1)),
        localDeviceInfoProvider.overrideWith((ref) async => fakeLocalDeviceInfo()),
        clipboardSettingsProvider.overrideWith((ref) async => ClipboardSettings(autoOcrImage: autoOcr)),
        clipboardSourceProvider.overrideWith(FakeClipboardSourceNotifier.new),
        tagProvider.overrideWith(FakeTagNotifier.new),
        syncPushProvider.overrideWith(() => syncPush),
        ocrServiceProvider.overrideWith((ref) => ocrService),
        modelResourceStatusProvider(ModelResourceId.ppocr).overrideWith((ref) async => _installed()),
      ],
    );
    await container.read(appDbProvider.future);
    await container.read(appPathsProvider.future);
    await container.read(clipboardSettingsProvider.future);
    await container.read(localDeviceInfoProvider.future);
    await container.read(clipboardSourceProvider.future);
    await container.read(tagProvider.future);
    await container.read(historyRecorderProvider.future);
  }

  /// 等待识别结果写入数据库。
  Future<History> waitOcrWritten(int id) async {
    for (var i = 0; i < 200; i++) {
      await Future<void>.delayed(const Duration(milliseconds: 20));
      final row = await db.historyDao.getById(id);
      if (row?.ocrText != null) {
        return row!;
      }
    }
    fail('识别结果未在预期时间内写入');
  }

  test('采集图片后自动识别并写回结果与同步记录', () async {
    await prepare();
    final file = File('${tempDir.path}/shot.png');
    await file.writeAsBytes([9, 9, 9]);
    final recorder = container.read(historyRecorderProvider.notifier);
    final history = History(
      id: 2001,
      uid: 0,
      time: '2026-12-30 10:00:00',
      content: file.path,
      type: HistoryContentType.image.value,
      devId: 'guid',
      top: false,
      sync: false,
      size: 3,
    );

    recorder.emitRaw(RawHistoryEvent(history: history, sync: false));
    final saved = await waitOcrWritten(history.id);

    expect(ocrService.calls, 1);
    expect(saved.ocrText, '截图文字');
    // 采集自身产生的 history 新增记录 + 识别结果产生的 historyOcr 记录
    expect(syncPush.pushed.map((r) => r.module.name), contains('historyOcr'));
  });

  test('开关关闭时采集图片不触发识别', () async {
    await prepare(autoOcr: false);
    final file = File('${tempDir.path}/shot2.png');
    await file.writeAsBytes([8, 8, 8]);
    final recorder = container.read(historyRecorderProvider.notifier);
    final history = History(
      id: 2002,
      uid: 0,
      time: '2026-12-30 10:00:01',
      content: file.path,
      type: HistoryContentType.image.value,
      devId: 'guid',
      top: false,
      sync: false,
      size: 3,
    );

    recorder.emitRaw(RawHistoryEvent(history: history, sync: false));
    // 等待采集落库完成
    for (var i = 0; i < 100 && await db.historyDao.getById(history.id) == null; i++) {
      await Future<void>.delayed(const Duration(milliseconds: 20));
    }
    await Future<void>.delayed(const Duration(milliseconds: 200));

    expect(ocrService.calls, 0);
    expect((await db.historyDao.getById(history.id))?.ocrText, isNull);
  });
}
