import 'dart:convert';

import 'package:clipshare/shared/utils/log.dart';

import '../models/ocr_layout.dart';
import '../models/ocr_layout_char.dart';
import '../models/ocr_layout_line.dart';

/// OCR 布局的 JSON 编解码。
///
/// 结构为 `[width, height, lines]`，行与字符同样用嵌套数组而非字段名，
/// 单张图的布局常在几十 KB 量级，去掉键名能显著压缩同步载荷。
/// 解析采用宽容策略：单行单字损坏只丢弃该行该字，整体无法解析才视为无布局。
class OcrLayoutCodec {
  OcrLayoutCodec._();

  static const _tag = 'OcrLayoutCodec';

  /// 坐标保留的小数位。
  static const _coordFractionDigits = 2;

  /// 解析入库或同步得到的布局 JSON；空值或整体结构非法时返回 null。
  static OcrLayout? tryParse(String? raw) {
    if (raw == null || raw.isEmpty) {
      return null;
    }
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List || decoded.length < 3) {
        return null;
      }
      final width = decoded[0];
      final height = decoded[1];
      final rawLines = decoded[2];
      if (width is! int || height is! int || rawLines is! List) {
        return null;
      }
      final lines = <OcrLayoutLine>[];
      for (final rawLine in rawLines) {
        final line = _parseLine(rawLine);
        if (line != null) {
          lines.add(line);
        }
      }
      if (lines.isEmpty) {
        return null;
      }
      return OcrLayout(width: width, height: height, lines: lines);
    } catch (err) {
      logger.warn(_tag, 'ocr layout parse failed: $err');
      return null;
    }
  }

  static String encode(OcrLayout layout) {
    return jsonEncode(<Object>[
      layout.width,
      layout.height,
      <Object>[
        for (final line in layout.lines)
          <Object>[
            line.text,
            _compactQuad(line.quad),
            <Object>[
              for (final char in line.chars) <Object>[char.text, _compactQuad(char.quad)],
            ],
          ],
      ],
    ]);
  }

  /// 编码前统一收窄坐标精度：布局可能由多处构造，只在编码处收窄才能
  /// 保证入库与同步的坐标精度一致。
  static List<List<double>> _compactQuad(List<List<double>> quad) {
    return <List<double>>[
      for (final point in quad) <double>[
        _round(point[0]),
        _round(point[1]),
      ],
    ];
  }

  /// 坐标去尾到固定小数位，避免浮点噪声进入同步载荷。
  static double _round(double value) => double.parse(value.toStringAsFixed(_coordFractionDigits));

  static OcrLayoutLine? _parseLine(Object? raw) {
    if (raw is! List || raw.length < 2) {
      return null;
    }
    final text = raw[0];
    if (text is! String) {
      return null;
    }
    final quad = _parseQuad(raw[1]);
    if (quad.isEmpty) {
      return null;
    }
    final chars = <OcrLayoutChar>[];
    if (raw.length >= 3 && raw[2] is List) {
      for (final rawChar in raw[2] as List) {
        final char = _parseChar(rawChar);
        if (char != null) {
          chars.add(char);
        }
      }
    }
    return OcrLayoutLine(text: text, quad: quad, chars: chars);
  }

  static OcrLayoutChar? _parseChar(Object? raw) {
    if (raw is! List || raw.length < 2) {
      return null;
    }
    final text = raw[0];
    if (text is! String || text.isEmpty) {
      return null;
    }
    final quad = _parseQuad(raw[1]);
    if (quad.isEmpty) {
      return null;
    }
    return OcrLayoutChar(text: text, quad: quad);
  }

  /// 解析四边形坐标，结构不合法时返回空列表。
  static List<List<double>> _parseQuad(Object? raw) {
    if (raw is! List || raw.length != 4) {
      return const <List<double>>[];
    }
    final quad = <List<double>>[];
    for (final rawPoint in raw) {
      if (rawPoint is! List || rawPoint.length != 2) {
        return const <List<double>>[];
      }
      final x = rawPoint[0];
      final y = rawPoint[1];
      if (x is! num || y is! num) {
        return const <List<double>>[];
      }
      quad.add(<double>[x.toDouble(), y.toDouble()]);
    }
    return quad;
  }
}
