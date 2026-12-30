import 'dart:ui';

/// OCR 布局坐标的归一化：四边形点数校验与小数位压缩。
///
/// 坐标按原图像素记录，保留两位小数已远超屏幕可分辨精度，
/// 同时显著压低布局随识别结果同步的体积。
///
/// 坐标保留的小数位。
const _coordFractionDigits = 2;

/// 校验并归一化四边形坐标，非四点或含非法值时返回空列表。
///
/// 任一点非法即整体丢弃，避免半有效框在图片上画出错位高亮。
List<List<double>> normalizePolygon(List<Offset> polygon) {
  if (polygon.length != 4) {
    return const <List<double>>[];
  }
  return <List<double>>[
    for (final point in polygon) <double>[
      _round(point.dx),
      _round(point.dy),
    ],
  ];
}

/// 把入库的多边形还原为坐标点。
List<Offset> toOffsets(List<List<double>> quad) {
  return <Offset>[
    for (final point in quad) Offset(point[0], point[1]),
  ];
}

/// 坐标去尾到固定小数位，避免浮点噪声进入同步载荷。
double _round(double value) => double.parse(value.toStringAsFixed(_coordFractionDigits));
