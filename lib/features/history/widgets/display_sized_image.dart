import 'package:flutter/widgets.dart';

/// 逻辑尺寸换算为物理像素数并向上取整，保证解码尺寸不低于显示所需；非正尺寸视为无界。
int? _physicalPixels(double? logical, double dpr) => logical == null || logical <= 0 ? null : (logical * dpr).ceil();

/// 按显示区域解码的图片。
///
/// 解码尺寸取显示区域有界维度的物理像素数，显存占用与解码耗时随显示尺寸而非原图尺寸变化；
/// 小于显示区域的图片保持原尺寸，宽高都无界时按原图解码。
class DisplaySizedImage extends StatelessWidget {
  const DisplaySizedImage({
    super.key,
    required this.image,
    this.width,
    this.fit,
    this.errorBuilder,
  });

  final ImageProvider<Object> image;

  /// 显示区域的固定宽度（逻辑像素）。
  final double? width;

  final BoxFit? fit;

  final ImageErrorWidgetBuilder? errorBuilder;

  @override
  Widget build(BuildContext context) {
    final dpr = MediaQuery.devicePixelRatioOf(context);
    return LayoutBuilder(
      builder: (context, constraints) {
        final displayWidth = width ?? (constraints.hasBoundedWidth ? constraints.maxWidth : null);
        final displayHeight = constraints.hasBoundedHeight ? constraints.maxHeight : null;
        final decodeWidth = _physicalPixels(displayWidth, dpr);
        final decodeHeight = _physicalPixels(displayHeight, dpr);
        if (decodeWidth == null && decodeHeight == null) {
          return Image(
            image: image,
            width: width,
            fit: fit,
            errorBuilder: errorBuilder,
          );
        }
        return Image(
          image: ResizeImage(image, width: decodeWidth, height: decodeHeight, policy: ResizeImagePolicy.fit),
          width: width,
          fit: fit,
          errorBuilder: errorBuilder,
        );
      },
    );
  }
}
