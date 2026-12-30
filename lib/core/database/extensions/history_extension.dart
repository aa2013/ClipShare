import 'dart:convert';
import 'dart:typed_data';

import 'package:clipshare/core/database/app_database.dart';
import 'package:clipshare/core/services/ocr/models/ocr_layout.dart';
import 'package:clipshare/core/services/ocr/models/ocr_layout_line.dart';
import 'package:clipshare/core/services/ocr/utils/ocr_layout_codec.dart';
import 'package:clipshare/l10n/l10n.dart';
import 'package:clipshare/shared/enums/history_content_type.dart';
import 'package:clipshare/shared/extensions/number_extension.dart';
import 'package:clipshare/shared/extensions/string_extension.dart';
import 'package:clipshare/shared/extensions/time_extension.dart';
import 'package:clipshare/shared/utils/log.dart';

const _historyExtTag = 'HistoryExt';
final _notificationCacheExpando = Expando<_HistoryNotificationCache>(
  'historyNotificationCache',
);

/// OCR 布局解析缓存：布局 JSON 只在记录首次访问时解析一次。
final _ocrLayoutExpando = Expando<OcrLayout>('historyOcrLayout');

/// 历史通知内容解析缓存。
///
/// Drift 生成的 History 不承载展示态字段，通知 JSON 与图片解码结果通过 Expando 按实例缓存。
class _HistoryNotificationCache {
  /// 通知内容 JSON 解析结果。
  final Map<String, dynamic> contentMap;

  /// 通知携带的图片，来源为 JSON 中的 base64 img 字段。
  final Uint8List? image;

  const _HistoryNotificationCache({
    required this.contentMap,
    this.image,
  });
}

/// 历史行对象的业务扩展，真实数据类由 Drift 生成。
extension HistoryExt on History {
  /// 深拷贝历史记录，沿用 Drift 生成的 JSON 序列化结构。
  History copy() => History.fromJson(toJson());

  /// 是否是图片历史。
  bool get isImage => type == HistoryContentType.image.value;

  /// 是否是文本历史。
  bool get isText => type == HistoryContentType.text.value;

  /// 是否是文件历史。
  bool get isFile => type == HistoryContentType.file.value;

  /// 是否是短信历史。
  bool get isSms => type == HistoryContentType.sms.value;

  /// 是否是通知历史。
  bool get isNotification => type == HistoryContentType.notification.value;

  /// 是否是富文本历史。
  bool get isRichText => type == HistoryContentType.richText.value;

  /// 大小是否按字数统计（文本类记录按字符数，其他类型按字节大小）。
  bool get sizeByWords => isText || isRichText || isSms || isNotification;

  /// 是否允许修改内容：仅文本记录可直接编辑。
  bool get canModifyContent => isText;

  /// 是否存在规则提取内容。
  bool get hasExtracted => extracted.isNotNullAndEmpty;

  /// 是否已有文字识别结果。
  bool get hasOcrText => ocrText.isNotNullAndEmpty;

  /// 识别结果的文字布局，用于预览页在图片上按字符选字。
  ///
  /// 布局是纯展示派生数据，缺失或解析失败时为空布局，调用方按
  /// [hasOcrLayout] 判断是否具备选区能力。
  OcrLayout get ocrLayout => _ocrLayoutCache;

  /// 是否支持文字识别：仅图片记录有识别意义。
  bool get canOcr => isImage;

  /// 是否需要在采集后自动识别：图片记录且尚无识别结果。
  ///
  /// 手动识别不受该判断限制，允许覆盖已有结果。
  bool get canAutoOcr => isImage && !hasOcrText;

  /// 布局解析结果缓存：同一记录在列表与预览页会被反复读取，避免重复 JSON 解析。
  ///
  /// Expando 不支持存 null，解析失败时缓存一个空布局，靠 [hasLines] 判定无几何。
  OcrLayout get _ocrLayoutCache => _ocrLayoutExpando[this] ??= _parseOcrLayout();

  /// 解析入库布局；缺失或非法时返回空布局占位。
  OcrLayout _parseOcrLayout() {
    final parsed = OcrLayoutCodec.tryParse(ocrData);
    if (parsed != null) {
      return parsed;
    }
    return const OcrLayout(width: 0, height: 0, lines: <OcrLayoutLine>[]);
  }

  /// 是否有可用于选字的文字布局。
  bool get hasOcrLayout => _ocrLayoutCache.lines.isNotEmpty;

  /// 历史记录展示时间。
  String get timeStr => getTimeStr();

  /// 通知内容 JSON 解析结果，非通知或解析失败时返回空 Map。
  Map<String, dynamic> get notificationContentMap => _notificationCache.contentMap;

  /// 通知携带的图片，非通知或图片解码失败时为空。
  Uint8List? get notificationImage => _notificationCache.image;

  /// 通知标题与正文组合后的展示文本。
  String? get notificationContent {
    if (!isNotification) {
      return null;
    }
    try {
      final title = notificationContentMap['title']?.toString() ?? '';
      final detail = notificationContentMap['content'] as String? ?? '';
      return '$title\n$detail';
    } catch (err, stack) {
      logger.error(_historyExtTag, err, stack);
      return null;
    }
  }

  /// 历史记录展示大小。
  ///
  /// 文本类记录按字符数展示，文件类记录按字节大小展示；通知按标题和正文长度重新计算。
  String get sizeText {
    var displaySize = size;
    if (sizeByWords) {
      if (isNotification) {
        final title = notificationContentMap['title'] as String? ?? '';
        final content = notificationContentMap['content'] as String? ?? '';
        displaySize = title.length + content.length;
      }
      return '$displaySize ${l10n.unitWord}';
    }
    return displaySize.sizeStr;
  }

  /// 获取历史记录的相对时间文案。
  String getTimeStr() {
    return DateTime.parse(time).simpleStr;
  }

  /// 获取通知解析缓存，首次访问时解析 JSON 与图片字段。
  _HistoryNotificationCache get _notificationCache {
    final cached = _notificationCacheExpando[this];
    if (cached != null) {
      return cached;
    }
    final cache = _parseNotificationCache();
    _notificationCacheExpando[this] = cache;
    return cache;
  }

  /// 解析通知 JSON，异常时返回空缓存并记录日志。
  _HistoryNotificationCache _parseNotificationCache() {
    if (!isNotification) {
      return const _HistoryNotificationCache(contentMap: {});
    }
    try {
      final decoded = jsonDecode(content);
      final contentMap = decoded is Map ? decoded.map((key, value) => MapEntry(key.toString(), value)) : <String, dynamic>{};
      final imageContent = contentMap['img'];
      Uint8List? image;
      if (imageContent is String && imageContent.isNotEmpty) {
        image = base64Decode(imageContent);
      }
      return _HistoryNotificationCache(contentMap: contentMap, image: image);
    } catch (err, stack) {
      logger.error(_historyExtTag, err, stack);
      return const _HistoryNotificationCache(contentMap: {});
    }
  }
}

/// History 排序比较器：置顶优先，其次 id 降序。
///
/// 比较规则：
/// 1. 置顶（[History.top] 为 true）的记录排在前面；
/// 2. 同为置顶或同为非置顶时，按 id 降序排列。
const Comparator<History> historyComparator = _compareHistoryTopIdDesc;

/// History 按“置顶优先、id 降序”规则比较。
int _compareHistoryTopIdDesc(History a, History b) {
  if (a.top != b.top) {
    return a.top ? -1 : 1;
  }
  return b.id.compareTo(a.id);
}

/// History 去重键提取函数：返回记录的 id，作为 SortedList 去重的键。
///
/// 同一条记录（同 id）在列表中只会保留一个；可传入 SortedList 的 keyOf 参数。
const Object? Function(History history) historyKeyOf = _historyKeyOfId;

/// History 提取 id 作为去重键。
Object? _historyKeyOfId(History history) => history.id;
