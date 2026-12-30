import 'package:ppocr_onnx/ppocr_onnx.dart';

import 'ocr_layout_line.dart';

/// OCR 文字布局：按行与字符保存识别出的文字区域，供预览页在图片上选字。
///
/// 坐标使用原图像素，序列化由 `OcrLayoutCodec` 负责。
/// 布局只是可重建的展示数据，解析失败一律视为无布局，不影响识别文本本身。
class OcrLayout {
  const OcrLayout({
    required this.width,
    required this.height,
    required this.lines,
  });

  /// 原图像素宽高，用于校验布局与当前图片是否匹配。
  final int width;
  final int height;

  final List<OcrLayoutLine> lines;

  /// 布局是否与给定图片尺寸匹配；尺寸不符时字符框必然错位，按无效处理。
  bool matchesSize(int otherWidth, int otherHeight) => width == otherWidth && height == otherHeight;

  /// 由识别结果构造布局；无任何有效行时返回 null。
  ///
  /// 存在带字符框的行就保留布局；缺字符框的行按整行一个选择单元，
  /// 个别行缺几何不应让整张图失去选区能力。
  static OcrLayout? fromOcrResult(OcrResult result) {
    final diagnostics = result.diagnostics;
    if (diagnostics == null) {
      return null;
    }
    final lines = <OcrLayoutLine>[];
    for (final OcrLine line in result.lines) {
      final normalizedLine = OcrLayoutLine.tryCreate(text: line.text, polygon: line.polygon, chars: line.chars);
      if (normalizedLine != null) {
        lines.add(normalizedLine);
      }
    }
    if (lines.isEmpty) {
      return null;
    }
    return OcrLayout(width: diagnostics.width, height: diagnostics.height, lines: lines);
  }

  /// 转为识别包的文本行，供预览页复用同一套 overlay 渲染。
  List<OcrLine> toOcrLines() => <OcrLine>[for (final line in lines) line.toOcrLine()];
}
