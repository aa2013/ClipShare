import 'dart:ui';

import 'ocr_layout_geometry.dart';

/// 单个字符的区域。
class OcrLayoutChar {
  const OcrLayoutChar({
    required this.text,
    required this.quad,
  });

  final String text;

  /// 字符外接四边形，顺序为左上、右上、右下、左下。
  final List<List<double>> quad;

  /// 校验并构造字符布局；字符为空或坐标点数不符时返回 null。
  static OcrLayoutChar? tryCreate({
    required String text,
    required List<Offset> polygon,
  }) {
    if (text.isEmpty) {
      return null;
    }
    final quad = normalizePolygon(polygon);
    if (quad.isEmpty) {
      return null;
    }
    return OcrLayoutChar(text: text, quad: quad);
  }
}
