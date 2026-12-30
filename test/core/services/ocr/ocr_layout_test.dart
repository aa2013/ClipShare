import 'dart:ui';

import 'package:clipshare/core/services/ocr/models/ocr_layout.dart';
import 'package:clipshare/core/services/ocr/models/ocr_layout_char.dart';
import 'package:clipshare/core/services/ocr/models/ocr_layout_line.dart';
import 'package:clipshare/core/services/ocr/utils/ocr_layout_codec.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ppocr_onnx/ppocr_onnx.dart';

/// 构造一个两字符行的布局，字符框水平平分。
OcrLayout _layout() {
  return const OcrLayout(
    width: 200,
    height: 300,
    lines: <OcrLayoutLine>[
      OcrLayoutLine(
        text: 'ab',
        quad: <List<double>>[
          <double>[0, 0],
          <double>[200, 0],
          <double>[200, 50],
          <double>[0, 50],
        ],
        chars: <OcrLayoutChar>[
          OcrLayoutChar(
            text: 'a',
            quad: <List<double>>[
              <double>[0, 0],
              <double>[100, 0],
              <double>[100, 50],
              <double>[0, 50],
            ],
          ),
          OcrLayoutChar(
            text: 'b',
            quad: <List<double>>[
              <double>[100, 0],
              <double>[200, 0],
              <double>[200, 50],
              <double>[100, 50],
            ],
          ),
        ],
      ),
    ],
  );
}

void main() {
  test('布局编解码往返后文本与坐标保持一致', () {
    final encoded = OcrLayoutCodec.encode(_layout());
    final parsed = OcrLayoutCodec.tryParse(encoded);
    expect(parsed, isNotNull);
    expect(parsed!.width, 200);
    expect(parsed.height, 300);
    expect(parsed.lines, hasLength(1));

    final line = parsed.lines.single;
    expect(line.text, 'ab');
    expect(line.quad, <List<double>>[
      <double>[0, 0],
      <double>[200, 0],
      <double>[200, 50],
      <double>[0, 50],
    ]);
    expect(line.chars.map((c) => c.text), <String>['a', 'b']);
    expect(line.chars.first.quad.first, <double>[0, 0]);
  });

  test('空值与非法结构解析为无布局', () {
    expect(OcrLayoutCodec.tryParse(null), isNull);
    expect(OcrLayoutCodec.tryParse(''), isNull);
    expect(OcrLayoutCodec.tryParse('not json'), isNull);
    expect(OcrLayoutCodec.tryParse('[1,2]'), isNull);
    expect(OcrLayoutCodec.tryParse('[200,300,[]]'), isNull);
    expect(OcrLayoutCodec.tryParse('{"width":1}'), isNull);
  });

  test('损坏的单行被丢弃，不影响其余行', () {
    // 第二行框只有 3 个点，应被跳过；第一行保留。
    const raw = '[200,300,[["ok",[[0,0],[10,0],[10,10],[0,10]],[["o",[[0,0],[5,0],[5,10],[0,10]]]]],'
        '["bad",[[0,0],[10,0],[10,10]]]]]';
    final parsed = OcrLayoutCodec.tryParse(raw);
    expect(parsed, isNotNull);
    expect(parsed!.lines, hasLength(1));
    expect(parsed.lines.single.text, 'ok');
    expect(parsed.lines.single.chars.single.text, 'o');
  });

  test('布局转回识别行时保留行框与字符框', () {
    final lines = _layout().toOcrLines();
    expect(lines, hasLength(1));
    final line = lines.single;
    expect(line.text, 'ab');
    expect(line.polygon, hasLength(4));
    expect(line.chars, hasLength(2));
    expect(line.chars.last.text, 'b');
    expect(line.chars.last.polygon.first.dx, 100);
  });

  test('由识别结果构造布局，缺少诊断信息时返回 null', () {
    // 没有 diagnostics 就无法知道原图尺寸，无法校验坐标是否可用。
    const result = OcrResult(lines: <OcrLine>[], detectMillis: 0, recognizeMillis: 0);
    expect(OcrLayout.fromOcrResult(result), isNull);
  });

  test('布局尺寸与图片不符时可被识别出来', () {
    final layout = _layout();
    expect(layout.matchesSize(200, 300), isTrue);
    expect(layout.matchesSize(201, 300), isFalse);
  });

  test('坐标保留两位小数，避免浮点噪声进入同步载荷', () {
    const layout = OcrLayout(
      width: 10,
      height: 10,
      lines: <OcrLayoutLine>[
        OcrLayoutLine(
          text: 'x',
          quad: <List<double>>[
            <double>[0.123456, 0.987654],
            <double>[10, 0],
            <double>[10, 10],
            <double>[0, 10],
          ],
          chars: <OcrLayoutChar>[],
        ),
      ],
    );
    final encoded = OcrLayoutCodec.encode(layout);
    expect(encoded.contains('0.12'), isTrue);
    expect(encoded.contains('0.123456'), isFalse);
  });
}
