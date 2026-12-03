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

  String get label {
    switch (this) {
      case HistoryContentType.unknown:
        return l10n.unknownHistoryContentType;
      case HistoryContentType.all:
        return l10n.allHistoryContentType;
      case HistoryContentType.text:
        return l10n.textHistoryContentType;
      case HistoryContentType.image:
        return l10n.imageHistoryContentType;
      case HistoryContentType.richText:
        return l10n.richTextHistoryContentType;
      case HistoryContentType.sms:
        return l10n.smsHistoryContentType;
      case HistoryContentType.file:
        return l10n.fileHistoryContentType;
      case HistoryContentType.notification:
        return l10n.notification;
    }
  }

  bool get isClipboard {
    switch (this) {
      case HistoryContentType.text:
      case HistoryContentType.image:
      case HistoryContentType.richText:
        return true;
      default:
        return false;
    }
  }

  static HistoryContentType parse(String value) => HistoryContentType.values.firstWhere(
        (e) => e.value.toUpperCase() == value.toUpperCase(),
        orElse: () {
          logger.debug('HistoryContentType', "key '$value' unknown");
          return HistoryContentType.unknown;
        },
      );

  static Map<String, String> get typeMap {
    var lst = HistoryContentType.values.where((e) => e != HistoryContentType.unknown).toList();
    Map<String, String> res = {};
    for (var t in lst) {
      res[t.label] = t.value;
    }
    return res;
  }
}
