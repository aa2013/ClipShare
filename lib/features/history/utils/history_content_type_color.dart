import 'package:clipshare/shared/enums/history_content_type.dart';
import 'package:clipshare_ui/clipshare_ui.dart';
import 'package:material_ui/material_ui.dart';

/// 内容类型对应的色块颜色。
Color historyContentTypeColor(BuildContext context, HistoryContentType type) {
  final colors = context.appColors;
  return switch (type) {
    .all => colors.brandFill,
    .text => colors.info,
    .image => colors.success,
    .file => colors.warning,
    .sms => colors.danger,
    .notification => colors.muted,
    .unknown || .richText => colors.muted,
  };
}