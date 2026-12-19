import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:clipshare/features/history/widgets/card/history_card_content.dart';
import 'package:clipshare/features/history/widgets/display_sized_image.dart';
import 'package:clipshare/features/history/widgets/history_drawer_content.dart';
import 'package:clipshare_ui/clipshare_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../helpers/history_notifier_fakes.dart';

/// 1×1 透明 PNG，作为磁盘上真实存在的图片文件。
const List<int> _tinyPng = [
  0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A, 0x00, 0x00, 0x00, 0x0D, //
  0x49, 0x48, 0x44, 0x52, 0x00, 0x00, 0x00, 0x01, 0x00, 0x00, 0x00, 0x01,
  0x08, 0x06, 0x00, 0x00, 0x00, 0x1F, 0x15, 0xC4, 0x89, 0x00, 0x00, 0x00,
  0x0D, 0x49, 0x44, 0x41, 0x54, 0x78, 0x9C, 0x63, 0xF8, 0xFF, 0xFF, 0x3F,
  0x00, 0x05, 0xFE, 0x02, 0xFE, 0xA7, 0x35, 0x81, 0x84, 0x00, 0x00, 0x00,
  0x00, 0x49, 0x45, 0x4E, 0x44, 0xAE, 0x42, 0x60, 0x82,
];

final Uint8List _tinyPngBytes = Uint8List.fromList(_tinyPng);

/// 固定测试视口的像素密度，用例结束后恢复默认。
void _setDpr(WidgetTester tester, double dpr) {
  tester.view.devicePixelRatio = dpr;
  addTearDown(tester.view.reset);
}

/// 搭建宿主应用。
Widget _buildApp(Widget child) {
  return MaterialApp(
    theme: CTheme.light(material: const CMaterialConfig(useBlur: false)),
    home: Scaffold(body: child),
  );
}

/// 生成指定尺寸的纯色 PNG。
Future<Uint8List?> _encodePng(WidgetTester tester, int width, int height) {
  return tester.runAsync(() async {
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);
    canvas.drawRect(
      Rect.fromLTWH(0, 0, width.toDouble(), height.toDouble()),
      Paint()..color = const Color(0xFF336699),
    );
    final image = await recorder.endRecording().toImage(width, height);
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    image.dispose();
    return data!.buffer.asUint8List();
  });
}

/// 把 1×1 PNG 写入临时目录并返回路径，用例结束后删除。
String _writeTinyPng() {
  final dir = Directory.systemTemp.createTempSync('display_sized_image_test');
  addTearDown(() => dir.deleteSync(recursive: true));
  final file = File('${dir.path}${Platform.pathSeparator}tiny.png');
  file.writeAsBytesSync(_tinyPngBytes);
  return file.path;
}

/// 取当前图片组件实际用于解码的缩放 provider。
ResizeImage _resizedProvider(WidgetTester tester) {
  final provider = tester.widget<Image>(find.byType(Image)).image;
  expect(provider, isA<ResizeImage>());
  return provider as ResizeImage;
}

/// 等待所有图片组件拿到解码结果。
Future<void> _waitForImages(WidgetTester tester) async {
  for (var i = 0; i < 100; i++) {
    final rawImages = tester.widgetList<RawImage>(find.byType(RawImage)).toList();
    if (rawImages.isNotEmpty && rawImages.every((raw) => raw.image != null)) {
      return;
    }
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
    await tester.pump();
  }
  fail('图片在限定时间内未完成解码');
}

void main() {
  group('DisplaySizedImage', () {
    testWidgets('宽高都有界时按区域有界维度的物理像素数解码，向上取整', (tester) async {
      _setDpr(tester, 1.25);
      await tester.pumpWidget(
        _buildApp(
          SizedBox(
            width: 400,
            height: 48.3,
            child: DisplaySizedImage(image: MemoryImage(_tinyPngBytes)),
          ),
        ),
      );

      final provider = _resizedProvider(tester);
      expect(provider.width, 500);
      expect(provider.height, 61);
      expect(provider.policy, ResizeImagePolicy.fit);
      expect(provider.allowUpscaling, isFalse);
    });

    testWidgets('高度无界时只限制宽度', (tester) async {
      _setDpr(tester, 1.25);
      await tester.pumpWidget(
        _buildApp(
          SizedBox(
            width: 400,
            child: SingleChildScrollView(
              child: DisplaySizedImage(image: MemoryImage(_tinyPngBytes)),
            ),
          ),
        ),
      );

      final provider = _resizedProvider(tester);
      expect(provider.width, 500);
      expect(provider.height, isNull);
    });

    testWidgets('区域某一维为 0 时不限制该维度', (tester) async {
      _setDpr(tester, 1);
      await tester.pumpWidget(
        _buildApp(
          SizedBox(
            width: 400,
            height: 0,
            child: DisplaySizedImage(image: MemoryImage(_tinyPngBytes)),
          ),
        ),
      );

      final provider = _resizedProvider(tester);
      expect(provider.width, 400);
      expect(provider.height, isNull);
    });

    testWidgets('宽高都无界时按原图解码', (tester) async {
      await tester.pumpWidget(
        _buildApp(
          Align(
            alignment: Alignment.topLeft,
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: SingleChildScrollView(
                child: DisplaySizedImage(image: MemoryImage(_tinyPngBytes)),
              ),
            ),
          ),
        ),
      );

      final provider = tester.widget<Image>(find.byType(Image)).image;
      expect(provider, isA<MemoryImage>());
    });

    testWidgets('宽度与适配方式原样透传给图片', (tester) async {
      _setDpr(tester, 1);
      await tester.pumpWidget(
        _buildApp(
          SizedBox(
            width: 400,
            child: SingleChildScrollView(
              child: DisplaySizedImage(
                image: MemoryImage(_tinyPngBytes),
                width: 200,
                fit: BoxFit.contain,
              ),
            ),
          ),
        ),
      );

      final image = tester.widget<Image>(find.byType(Image));
      expect(image.width, 200);
      expect(image.fit, BoxFit.contain);
      expect(_resizedProvider(tester).width, 200);
    });

    testWidgets('大图按显示尺寸解码，布局尺寸与整张解码一致', (tester) async {
      _setDpr(tester, 1);
      final png = (await _encodePng(tester, 320, 160))!;
      await tester.pumpWidget(
        _buildApp(
          Align(
            alignment: Alignment.topLeft,
            child: Column(
              children: [
                SizedBox(width: 100, height: 40, child: DisplaySizedImage(image: MemoryImage(png))),
                SizedBox(width: 100, height: 40, child: Image(image: MemoryImage(png))),
              ],
            ),
          ),
        ),
      );
      await _waitForImages(tester);

      final rawImages = tester.widgetList<RawImage>(find.byType(RawImage)).toList();
      expect((rawImages[0].image!.width, rawImages[0].image!.height), (80, 40));
      expect((rawImages[1].image!.width, rawImages[1].image!.height), (320, 160));
      expect(tester.getSize(find.byType(RawImage).first), tester.getSize(find.byType(RawImage).last));
    });
  });

  group('历史图片解码尺寸', () {
    testWidgets('卡片缩略图按内容区尺寸解码', (tester) async {
      _setDpr(tester, 1.25);
      final history = testHistory(content: _writeTinyPng(), type: .image);
      await tester.pumpWidget(
        _buildApp(
          SizedBox(
            width: 300,
            height: 48.3,
            child: Align(alignment: Alignment.centerLeft, child: HistoryCardContent(history: history)),
          ),
        ),
      );

      final provider = _resizedProvider(tester);
      expect(provider.width, 375);
      expect(provider.height, 61);
    });

    testWidgets('详情抽屉的图片按抽屉宽度解码', (tester) async {
      _setDpr(tester, 1.25);
      final history = testHistory(content: _writeTinyPng(), type: .image);
      await tester.pumpWidget(
        _buildApp(
          SizedBox(
            width: 344,
            child: HistoryDrawerContentView(history: history),
          ),
        ),
      );

      expect(tester.widget<DisplaySizedImage>(find.byType(DisplaySizedImage)).width, 344);
      final provider = _resizedProvider(tester);
      expect(provider.width, 430);
      expect(provider.height, isNull);
    });
  });
}
