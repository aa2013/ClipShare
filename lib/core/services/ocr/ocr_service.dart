import 'dart:typed_data';

import 'package:clipshare/core/services/model_resource/enums/model_resource_id.dart';
import 'package:clipshare/core/services/model_resource/model_resource_service.dart';
import 'package:clipshare/shared/utils/log.dart';
import 'package:ppocr_onnx/ppocr_onnx.dart';

/// 本地 OCR 服务：按模型资源目录懒加载识别引擎，按需调用。
///
/// 模型会话由 [OcrWorker] 在独立 isolate 内创建，识别请求串行执行；
/// 场景切换（如更换模型文件）后由 [reset] 释放，下次识别重新加载。
class OcrService {
  static const _tag = 'OcrService';

  /// 模型资源服务，统一解析模型目录与检查必需文件。
  final ModelResourceService _resourceService;

  OcrWorker? _worker;
  Future<int>? _loading;

  OcrService({
    required this._resourceService,
  });

  /// 解析 OCR 模型目录，目录内需包含检测模型、识别模型与字典三个文件。
  Future<String> resolveModelDirPath() => _resourceService.resolveDirPath(ModelResourceId.ppocr);

  /// 模型是否已加载完成，用于避免重复展示初始化 loading。
  bool get isLoaded => _worker != null;

  /// 加载模型并返回加载耗时（毫秒）；并发调用合并为一次加载。
  Future<int> ensureLoaded() {
    if (_worker != null) {
      return Future<int>.value(0);
    }
    return _loading ??= _load().whenComplete(() => _loading = null);
  }

  /// 识别图片中的文字；模型未加载时先加载，模型文件缺失时抛出 [StateError]。
  Future<OcrResult> recognize(Uint8List imageBytes, {OcrMode mode = OcrMode.fast}) async {
    await ensureLoaded();
    final worker = _worker;
    if (worker == null) {
      throw StateError('OCR model is not loaded');
    }
    return worker.run(imageBytes, mode: mode);
  }

  /// 释放已加载的模型，下次识别按最新模型文件重新初始化。
  Future<void> reset() => _releaseWorker();

  /// 释放服务持有的 worker，由 Riverpod onDispose 调用；等待在途加载结束。
  Future<void> dispose() async {
    try {
      await _loading;
    } catch (_) {
      // 加载失败时 worker 已由加载流程回收，此处只需释放成功加载的模型。
    }
    await _releaseWorker();
  }

  /// 校验模型文件后创建 worker；加载失败时回收本次创建的 worker 以便重试。
  Future<int> _load() async {
    await _releaseWorker();
    final status = await _resourceService.checkStatus(ModelResourceId.ppocr);
    if (!status.installed) {
      throw StateError('OCR model files are missing: ${status.dirPath}');
    }
    final worker = OcrWorker(modelPath: status.dirPath);
    try {
      final millis = await worker.start();
      _worker = worker;
      return millis;
    } catch (err, stack) {
      logger.error(_tag, err, stack);
      await worker.dispose();
      rethrow;
    }
  }

  /// 先清空已加载状态再释放 worker，避免释放期间被新的识别命中。
  Future<void> _releaseWorker() async {
    final worker = _worker;
    _worker = null;
    await worker?.dispose();
  }
}
