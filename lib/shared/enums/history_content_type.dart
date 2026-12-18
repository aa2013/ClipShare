import 'package:clipshare/l10n/l10n.dart';
import 'package:clipshare/shared/utils/log.dart';

enum HistoryContentType {
  unknown(value: 'unknown', order: 9999),
  all(value: '', order: 9999),
  text(value: 'Text', order: 1),
  image(value: 'Image', order: 2),
  richText(value: 'RichText', order: 3),
  sms(value: 'Sms', order: 4),
  file(value: 'File', order: 5),
  notification(value: 'Notification', order: 5);

  const HistoryContentType({
    required this.value,
    required this.order,
  });

  final String value;
  final int order;

  /// 可筛选的内容类型。
  static const List<HistoryContentType> filterable = [
    all,
    text,
    image,
    file,
    sms,
    notification,
  ];

  /// 脚本详情中展示的全部具体历史类型（图片、文件当前仅展示不可选）。
  static const List<HistoryContentType> scriptTypes = [
    text,
    richText,
    image,
    file,
    sms,
    notification,
  ];

  /// 当前版本允许脚本处理的历史类型。
  bool get scriptSupported =>
      this == .text ||
      this == .richText ||
      this == .sms ||
      this == .notification;

  String get label {
    switch (this) {
      case .unknown:
        return l10n.unknownHistoryContentType;
      case .all:
        return l10n.allHistoryContentType;
      case .text:
        return l10n.textHistoryContentType;
      case .image:
        return l10n.imageHistoryContentType;
      case .richText:
        return l10n.richTextHistoryContentType;
      case .sms:
        return l10n.smsHistoryContentType;
      case .file:
        return l10n.fileHistoryContentType;
      case .notification:
        return l10n.notification;
    }
  }

  bool get isClipboard {
    switch (this) {
      case .text:
      case .image:
      case .richText:
        return true;
      default:
        return false;
    }
  }

  static HistoryContentType parse(String value) => HistoryContentType.values.firstWhere(
        (e) => e.value.toUpperCase() == value.toUpperCase(),
        orElse: () {
          logger.debug('HistoryContentType', "key '$value' unknown");
          return .unknown;
        },
      );

  static Map<String, String> get typeMap {
    var lst = HistoryContentType.values.where((e) => e != .unknown).toList();
    Map<String, String> res = {};
    for (var t in lst) {
      res[t.label] = t.value;
    }
    return res;
  }
}
