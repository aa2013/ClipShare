import 'package:clipshare/features/device/utils/device_grid.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('resolveDeviceGridColumns', () {
    test('窄屏不足一列时保持一列', () {
      expect(resolveDeviceGridColumns(328), 1);
      expect(resolveDeviceGridColumns(240), 1);
    });

    test('刚好容纳两列的最小宽度返回两列', () {
      expect(resolveDeviceGridColumns(492), 2);
    });

    test('宽屏按最小卡宽与间距计算多列', () {
      expect(resolveDeviceGridColumns(800), 3);
      expect(resolveDeviceGridColumns(1000), 4);
    });

    test('非法宽度回退为一列', () {
      expect(resolveDeviceGridColumns(0), 1);
      expect(resolveDeviceGridColumns(double.infinity), 1);
    });
  });
}
