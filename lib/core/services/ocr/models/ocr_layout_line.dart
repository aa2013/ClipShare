import 'dart:ui';

import 'package:ppocr_onnx/ppocr_onnx.dart';

import 'ocr_layout_char.dart';
import 'ocr_layout_geometry.dart';

/// 一行文字的区域与字符级几何。
class OcrLayoutLine {
  const OcrLayoutLine({
    required this.text,
    required this.quad,
    required this.chars,
  });

  final String text;

  /// 行外接四边形，顺序为左上、右上、右下、左下。
  final List<List<double>> quad;

  /// 字符级几何；为空时该行按整行一个选择单元处理。
  final List<OcrLayoutChar> chars;

  /// 校验并构造一行布局；行框点数非法时返回 null，非法字符逐个丢弃。
  static OcrLayoutLine? tryCreate({
    required String text,
    required List<Offset> polygon,
    required List<OcrChar> chars,
  }) {
    final quad = normalizePolygon(polygon);
    if (quad.isEmpty) {
      return null;
    }
    return OcrLayoutLine(
      text: text,
      quad: quad,
      chars: <OcrLayoutChar>[
        for (final char in chars)
          if (OcrLayoutChar.tryCreate(text: char.text, polygon: char.polygon) case final created?) created,
      ],
    );
  }

  /// 转为识别包的文本行；无字符几何时只给行框，组件退化为整行选择。
  OcrLine toOcrLine() {
    return OcrLine(
      text: text,
      confidence: 1,
      polygon: toOffsets(quad),
      chars: <OcrChar>[
        for (final char in chars)
          OcrChar(
            text: char.text,
            confidence: 1,
            polygon: toOffsets(char.quad),
          ),
      ],
    );
  }
}
