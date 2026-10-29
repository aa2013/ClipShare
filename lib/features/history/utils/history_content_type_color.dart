import 'package:clipshare/shared/enums/history_content_type.dart';
import 'package:clipshare_ui/clipshare_ui.dart';
import 'package:flutter/material.dart';

/// 内容类型对应的色块颜色。
Color historyContentTypeColor(BuildContext context, HistoryContentType type) {
  final colors = context.appColors;
  return switch (type) {
    HistoryContentType.all => colors.brandFill,
    HistoryContentType.text => colors.info,
    HistoryContentType.image => colors.success,
    HistoryContentType.file => colors.warning,
    HistoryContentType.sms => colors.danger,
    HistoryContentType.notification => colors.muted,
    HistoryContentType.unknown || HistoryContentType.richText => colors.muted,
  };
}