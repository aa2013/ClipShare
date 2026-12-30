import 'dart:async';
import 'dart:io';

import 'package:clipshare/core/database/app_database.dart';
import 'package:clipshare/core/database/app_database_provider.dart';
import 'package:clipshare/core/database/extensions/history_extension.dart';
import 'package:clipshare/core/runtime/snowflake/id_provider.dart';
import 'package:clipshare/core/services/device/local_device_info.dart';
import 'package:clipshare/core/services/device/local_device_info_provider.dart';
import 'package:clipshare/core/services/history/history_event.dart';
import 'package:clipshare/core/services/history/history_recorder_provider.dart';
import 'package:clipshare/core/services/model_resource/enums/model_resource_id.dart';
import 'package:clipshare/core/services/model_resource/model_resource_provider.dart';
import 'package:clipshare/core/services/ocr/models/ocr_layout.dart';
import 'package:clipshare/core/services/ocr/ocr_provider.dart';
import 'package:clipshare/core/services/ocr/utils/ocr_layout_codec.dart';
import 'package:clipshare/core/services/transport/message_sync/sync_push_provider.dart';
import 'package:clipshare/core/settings/clipboard/clipboard_settings_provider.dart';
import 'package:clipshare/shared/utils/log.dart';
import 'package:clipshare/shared/utils/snowflake.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'history_ocr_provider.g.dart';

/// 历史图片文字识别编排：串行执行识别请求、维护进行中的记录 id、写回结果。
///
/// 识别只在本机采集或用户手动触发时执行，同步接收端从不识别图片。
@Riverpod(keepAlive: true)
class HistoryOcrNotifier extends _$HistoryOcrNotifier {
  static const tag = 'HistoryOcrNotifier';

  /// 串行链：保证同一时刻只读取一张图片，避免连拍时把多张大图一次性读入内存。
  Future<void> _chain = Future<void>.value();

  Snowflake get _idGenerator => ref.read(idProvider);

  BaseDeviceInfo get _self => ref.read(localDeviceInfoProvider).requireValue.baseDeviceInfo;

  SyncPushNotifier get _syncPushNotifier => ref.read(syncPushProvider.notifier);

  HistoryRecorderNotifier get _historyRecorder => ref.read(historyRecorderProvider.notifier);

  Future<AppDatabase> get _appDb => ref.read(appDbProvider.future);

  @override
  Set<int> build() => const <int>{};

  /// 采集后自动识别：仅在开关开启、图片记录尚无结果且模型已安装时执行，否则静默跳过。
  void recognizeAfterCapture(History history) {
    if (!history.canAutoOcr) {
      return;
    }
    unawaited(_enqueueIfReady(history, checkAutoOcrSetting: true));
  }

  /// 手动识别：不检查开关与已有结果，允许覆盖，模型缺失时静默跳过。
  void recognizeManually(History history) {
    if (!history.canOcr) {
      return;
    }
    unawaited(_enqueueIfReady(history, checkAutoOcrSetting: false));
  }

  /// 是否正在识别指定记录。
  bool isRecognizing(int historyId) => state.contains(historyId);

  /// 前置校验通过后串行执行识别；校验失败不打日志，避免连拍图片时刷屏。
  Future<void> _enqueueIfReady(History history, {required bool checkAutoOcrSetting}) async {
    final id = history.id;
    if (state.contains(id)) {
      return;
    }
    if (checkAutoOcrSetting) {
      final settings = await ref.read(clipboardSettingsProvider.future);
      if (!settings.autoOcrImage) {
        return;
      }
    }
    final status = await ref.read(modelResourceStatusProvider(ModelResourceId.ppocr).future);
    if (!status.installed) {
      return;
    }
    // 校验期间可能有同一记录再次入队，重复入队只执行一次
    if (state.contains(id)) {
      return;
    }
    state = {...state, id};
    _chain = _chain.then((_) => _run(history)).catchError((Object err, StackTrace stack) {
      logger.warn(tag, 'ocr task failed: $err');
    });
  }

  /// 执行一次识别并写回结果；进行中状态在识别结束时移除，异常同样会移除。
  Future<void> _run(History history) async {
    final id = history.id;
    try {
      final file = File(history.content);
      if (!await file.exists()) {
        logger.warn(tag, 'ocr skipped because image file is missing. historyId=$id');
        return;
      }
      final bytes = await file.readAsBytes();
      final result = await ref.read(ocrServiceProvider).recognize(bytes);
      final text = result.fullText.trim();
      // 空结果不写库：该字段无「删除」语义，保持为空即可
      if (text.isEmpty) {
        return;
      }
      // 布局与文本同批写回；布局编码失败时只失去选字能力，文本照常落库
      final layout = OcrLayout.fromOcrResult(result);
      final ocrData = layout == null ? null : OcrLayoutCodec.encode(layout);
      final saved = await _writeBack(history, text, ocrData);
      if (saved == null) {
        return;
      }
      _historyRecorder.emitDelta(HistoryDeltaEvent(history: saved, operation: .update));
    } on StateError catch (err) {
      logger.warn(tag, 'ocr skipped because model is not ready. historyId=$id, err=$err');
    } catch (err, stack) {
      logger.warn(tag, 'ocr failed. historyId=$id, err=$err, stack=$stack');
    } finally {
      state = state.where((item) => item != id).toSet();
    }
  }

  /// 写回识别结果与文字布局并推送 `historyOcr` 变更；记录已被删除时返回 null。
  Future<History?> _writeBack(History history, String text, String? ocrData) async {
    final db = await _appDb;
    final dao = db.historyDao;
    final success = await dao.updateHistoryOcrTextAndNotify(
      history.id,
      text,
      _idGenerator,
      _self,
      _syncPushNotifier,
      ocrData: ocrData,
    );
    if (!success) {
      return null;
    }
    return dao.getById(history.id);
  }
}
