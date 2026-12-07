import 'package:clipshare/shared/enums/history_content_type.dart';

import 'quick_bar_tone.dart';

/// 快捷栏条目：内容类型或标签二选一，颜色可选覆盖。
///
/// 颜色优先级：自定义色 [colorArgb] > 预置色档 [tone] > 类型/标签默认色。
class QuickBarItemConfig {
  const QuickBarItemConfig._({
    this.type,
    this.tag,
    this.tone,
    this.colorArgb,
  }) : assert((type == null) != (tag == null), 'type 与 tag 必须二选一');

  /// 内容类型条目（含固定首位的「全部」）。
  const QuickBarItemConfig.forType(
    this.type, {
    this.tone,
    this.colorArgb,
  }) : tag = null;

  /// 标签条目。
  const QuickBarItemConfig.forTag(
    this.tag, {
    this.tone,
    this.colorArgb,
  }) : type = null;

  /// 固定首位的「全部」。
  const QuickBarItemConfig.all()
      : type = HistoryContentType.all,
        tag = null,
        tone = null,
        colorArgb = null;

  final HistoryContentType? type;
  final String? tag;
  final QuickBarTone? tone;

  /// 用户自定义颜色（ARGB）；为空表示未覆盖。
  final int? colorArgb;

  /// 是否为固定首位的「全部」。
  bool get isAll => tag == null && type == HistoryContentType.all;

  /// 列表 key 与标签筛选的稳定标识。
  String get key {
    if (isAll) {
      return 'all';
    }
    if (tag != null) {
      return 'tag:$tag';
    }
    return 'type:${type?.value ?? ''}';
  }

  /// 指定预置色档，清空自定义色。
  QuickBarItemConfig withTone(QuickBarTone tone) {
    return QuickBarItemConfig._(type: type, tag: tag, tone: tone);
  }

  /// 指定自定义色，清空预置色档。
  QuickBarItemConfig withCustomColor(int argb) {
    return QuickBarItemConfig._(type: type, tag: tag, colorArgb: argb);
  }

  /// 清除全部颜色覆盖，回到默认色。
  QuickBarItemConfig withoutColorOverride() {
    return QuickBarItemConfig._(type: type, tag: tag);
  }

  /// 解析存储的条目；type/tag 均非法时返回 null。
  static QuickBarItemConfig? tryFromJson(Map<String, dynamic> map) {
    final tag = map['tag']?.toString() ?? '';
    final tone = QuickBarTone.parse(map['tone']?.toString());
    final rawColor = map['color'];
    final colorArgb = rawColor is num ? rawColor.toInt() : null;
    if (tag.isNotEmpty) {
      return QuickBarItemConfig._(
        tag: tag,
        tone: tone,
        colorArgb: colorArgb,
      );
    }
    final type = HistoryContentType.parse(map['type']?.toString() ?? '');
    if (!HistoryContentType.filterable.contains(type)) {
      return null;
    }
    return QuickBarItemConfig._(
      type: type,
      tone: tone,
      colorArgb: colorArgb,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'type': type?.value,
      'tag': tag,
      'tone': tone?.name,
      'color': colorArgb,
    };
  }

  @override
  bool operator ==(Object other) {
    return other is QuickBarItemConfig &&
        other.type == type &&
        other.tag == tag &&
        other.tone == tone &&
        other.colorArgb == colorArgb;
  }

  @override
  int get hashCode => Object.hash(type, tag, tone, colorArgb);
}
